//
//  VisionSpikeNode.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

#if DEBUG
import SpriteKit

/// Spike of wall-occluded vision, lighting, and fog of war using polar shadow maps.
///
/// While in the scene, this node applies ``VisionShader`` to each image map, treats the first few tokens as
/// viewers, and draws a hard-coded set of walls. Everything the model would eventually provide is hard-coded here:
/// - walls and the lit room, see ``walls(gridSize:)`` and ``room(gridSize:)``,
/// - the first token carries a torch (20 ft. bright, 20 ft. more dim), the others have 60 ft. darkvision.
///
/// Unverified assumptions, all easy to see if wrong:
/// - `v_tex_coord` (0, 0) is the bottom-left of the sprite, and row 0 of texture data is the bottom row. If the
///   vision or the fog comes out mirrored vertically, one of these is wrong.
/// - ``SKMutableTexture`` contents are sampled raw, with no color management.
final class VisionSpikeNode: SKNode {
    /// Fog of war texels per grid square, in each direction.
    static let fogTexelsPerSquare: CGFloat = 4

    /// Largest fog of war texture dimension.
    static let maxFogDimension = 1024

    /// Geometry of a map in the scene, and of its fog texture.
    private struct MapGeometry: Equatable {
        /// Scene position of the map's bottom-left corner.
        var origin: CGPoint

        /// Scene vector along the map's bottom edge.
        var axisU: CGVector

        /// Scene vector along the map's left edge.
        var axisV: CGVector

        var fogWidth: Int
        var fogHeight: Int

        /// Returns the scene position of a texture coordinate.
        func point(u: CGFloat, v: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + u * axisU.dx + v * axisV.dx,
                    y: origin.y + u * axisU.dy + v * axisV.dy)
        }
    }

    /// Shader, uniforms, and fog of war for a single map.
    @MainActor
    private final class MapState {
        var geometry: MapGeometry

        let shader: SKShader
        let fogTexture: SKMutableTexture

        /// RGBA8 fog pixels; 255 where revealed.
        private var fogPixels: [UInt8]

        private let origin = SKUniform(name: "u_origin", vectorFloat2: .zero)
        private let axisU = SKUniform(name: "u_axis_u", vectorFloat2: .zero)
        private let axisV = SKUniform(name: "u_axis_v", vectorFloat2: .zero)
        private let ambient = SKUniform(name: "u_ambient", float: 0)
        private let room = SKUniform(name: "u_room", vectorFloat4: .zero)
        private let roomLevel = SKUniform(name: "u_room_level", float: 0)
        private let maxDistance = SKUniform(name: "u_max_distance", float: 0)
        private let bias = SKUniform(name: "u_bias", float: 0)
        private let viewers: [SKUniform]
        private let lights: [SKUniform]

        init(geometry: MapGeometry, mapTextureSize: CGSize, depthTexture: SKTexture) {
            self.geometry = geometry

            fogPixels = Array(repeating: 0, count: geometry.fogWidth * geometry.fogHeight * 4)
            fogTexture = SKMutableTexture(size: CGSize(width: geometry.fogWidth, height: geometry.fogHeight))
            fogTexture.filteringMode = .linear

            viewers = (0..<VisionShader.maxViewers).map {
                SKUniform(name: VisionShader.viewerUniform($0), vectorFloat4: .zero)
            }
            lights = (0..<VisionShader.maxViewers).map {
                SKUniform(name: VisionShader.lightUniform($0), vectorFloat2: .zero)
            }

            let texel = SKUniform(name: "u_texel",
                                  vectorFloat2: SIMD2(Float(1 / mapTextureSize.width),
                                                      Float(1 / mapTextureSize.height)))

            var uniforms: [SKUniform] = [
                origin, axisU, axisV, texel, ambient, room, roomLevel, maxDistance, bias,
                SKUniform(name: "u_depth", texture: depthTexture),
                SKUniform(name: "u_fog", texture: fogTexture),
            ]
            uniforms += viewers
            uniforms += lights
            shader = SKShader(source: VisionShader.source, uniforms: uniforms)

            // Texture contents are undefined until first written.
            fogTexture.replaceContents(with: fogPixels)
        }

        /// Updates the shader uniforms.
        func update(geometry: MapGeometry, vision: Vision, maxDistance: CGFloat) {
            self.geometry = geometry

            origin.vectorFloat2Value = SIMD2(Float(geometry.origin.x), Float(geometry.origin.y))
            axisU.vectorFloat2Value = SIMD2(Float(geometry.axisU.dx), Float(geometry.axisU.dy))
            axisV.vectorFloat2Value = SIMD2(Float(geometry.axisV.dx), Float(geometry.axisV.dy))

            ambient.floatValue = Float(vision.ambient.rawValue)
            room.vectorFloat4Value = SIMD4(Float(vision.room.rect.minX), Float(vision.room.rect.minY),
                                           Float(vision.room.rect.maxX), Float(vision.room.rect.maxY))
            roomLevel.floatValue = Float(vision.room.level.rawValue)
            self.maxDistance.floatValue = Float(maxDistance)
            bias.floatValue = Float(vision.bias)

            for index in 0..<VisionShader.maxViewers {
                if index < vision.viewers.count {
                    let viewer = vision.viewers[index]
                    viewers[index].vectorFloat4Value = SIMD4(Float(viewer.position.x), Float(viewer.position.y),
                                                             Float(viewer.darkvisionRadius), 1)
                    lights[index].vectorFloat2Value = SIMD2(Float(viewer.brightLightRadius),
                                                            Float(viewer.dimLightRadius))
                } else {
                    viewers[index].vectorFloat4Value = .zero
                    lights[index].vectorFloat2Value = .zero
                }
            }
        }

        /// Reveals the fog of war wherever the viewers can currently see.
        ///
        /// Already-revealed texels are skipped, so this gets cheaper as the map is explored. A real implementation
        /// would also limit itself to the bounds of what the moved viewer can see.
        func accumulateFog(_ vision: Vision) {
            var didChange = false

            for y in 0..<geometry.fogHeight {
                for x in 0..<geometry.fogWidth {
                    let index = (y * geometry.fogWidth + x) * 4
                    guard fogPixels[index] == 0 else { continue }

                    let point = geometry.point(u: (CGFloat(x) + 0.5) / CGFloat(geometry.fogWidth),
                                               v: (CGFloat(y) + 0.5) / CGFloat(geometry.fogHeight))
                    guard vision.level(at: point) > .darkness else { continue }

                    for channel in 0..<4 {
                        fogPixels[index + channel] = 255
                    }
                    didChange = true
                }
            }

            if didChange {
                fogTexture.replaceContents(with: fogPixels)
            }
        }
    }

    /// Texture of shadow maps, one viewer per row; see `VisionShader.depthRows`.
    private let depthTexture: SKMutableTexture

    /// Shape node drawing the walls.
    private let wallsNode = SKShapeNode()

    private var walls: [Wall] = []
    private var vision: Vision?
    private var mapStates: [Dungeon.Key: MapState] = [:]

    override init() {
        depthTexture = SKMutableTexture(size: CGSize(width: ShadowMap.defaultResolution,
                                                     height: VisionShader.depthRows))
        // Depths are packed across two channels, so they must never be interpolated.
        depthTexture.filteringMode = .nearest

        super.init()

        zPosition = DungeonScene.ZPosition.debug.rawValue

        wallsNode.strokeColor = .systemRed
        wallsNode.lineWidth = 3
        addChild(wallsNode)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    // MARK: Hard-coded Model

    /// Returns the walls: a room around the scene origin, split by an interior wall, with a doorway and a pillar.
    static func walls(gridSize: CGFloat) -> [Wall] {
        let segments: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            // Outer walls, with a doorway in the east wall.
            (-4, -3, 4, -3),
            (4, -3, 4, -1),
            (4, 0, 4, 3),
            (4, 3, -4, 3),
            (-4, 3, -4, -3),
            // Interior wall, open at the north end.
            (0, -3, 0, 1),
            // Pillar.
            (2, 1, 2.5, 1),
            (2.5, 1, 2.5, 1.5),
            (2.5, 1.5, 2, 1.5),
            (2, 1.5, 2, 1),
        ]

        return segments.map { startX, startY, endX, endY in
            Wall(start: CGPoint(x: startX * gridSize, y: startY * gridSize),
                 end: CGPoint(x: endX * gridSize, y: endY * gridSize))
        }
    }

    /// Returns the lit room: the west half of the room is in bright light, everywhere else is in darkness.
    static func room(gridSize: CGFloat) -> LitArea {
        LitArea(rect: CGRect(x: -4 * gridSize, y: -3 * gridSize, width: 4 * gridSize, height: 6 * gridSize),
                level: .bright)
    }

    // MARK: Update

    /// Updates the vision from the current positions of the scene's token and map nodes.
    ///
    /// Call once per frame after the scene has updated its nodes.
    func update() {
        guard let scene = scene as? DungeonScene else { return }
        let gridSize = scene.dungeon.gridSize.width
        let maxDistance = 200 * gridSize

        if walls.isEmpty {
            walls = Self.walls(gridSize: gridSize)
            drawWalls()
        }

        // Token node positions are used rather than the model so that vision follows a token as it is dragged.
        let viewers = scene.childNodes(withType: TokenNode.self)
            .prefix(VisionShader.maxViewers)
            .enumerated()
            .map { index, tokenNode in
                if index == 0 {
                    Viewer(position: tokenNode.position,
                           brightLightRadius: 4 * gridSize,
                           dimLightRadius: 8 * gridSize)
                } else {
                    Viewer(position: tokenNode.position, darkvisionRadius: 12 * gridSize)
                }
            }

        let viewersDidChange = viewers != vision?.viewers
        if viewersDidChange {
            vision = Vision(ambient: .darkness,
                            room: Self.room(gridSize: gridSize),
                            viewers: viewers,
                            walls: walls,
                            bias: 0.15 * gridSize,
                            maxDistance: maxDistance)
            uploadShadowMaps()
        }
        guard let vision else { return }

        for mapNode in scene.childNodes(withType: MapNode.self) {
            // Video maps would need wrapping in an SKEffectNode to take a shader; not handled by the spike.
            guard let spriteNode = mapNode.spriteNode,
                  let mapTexture = spriteNode.texture else { continue }

            let geometry = geometry(of: mapNode, in: scene, gridSize: gridSize)

            // The fog is discarded if the map changes size; a real implementation would resample it.
            let state: MapState
            var geometryDidChange = true
            if let existingState = mapStates[mapNode.key],
               existingState.geometry.fogWidth == geometry.fogWidth,
               existingState.geometry.fogHeight == geometry.fogHeight
            {
                state = existingState
                geometryDidChange = existingState.geometry != geometry
            } else {
                state = MapState(geometry: geometry, mapTextureSize: mapTexture.size(), depthTexture: depthTexture)
                mapStates[mapNode.key] = state
            }

            state.update(geometry: geometry, vision: vision, maxDistance: maxDistance)
            if spriteNode.shader !== state.shader {
                spriteNode.shader = state.shader
            }

            if viewersDidChange || geometryDidChange {
                state.accumulateFog(vision)
            }
        }
    }

    /// Removes the vision shader from the maps in a scene.
    static func removeShaders(from scene: DungeonScene) {
        for mapNode in scene.childNodes(withType: MapNode.self) where mapNode.spriteNode?.shader != nil {
            mapNode.spriteNode?.shader = nil
        }
    }

    /// Returns the geometry of a map in scene coordinates.
    private func geometry(of mapNode: MapNode, in scene: DungeonScene, gridSize: CGFloat) -> MapGeometry {
        let bounds = mapNode.bounds
        let origin = scene.convert(CGPoint(x: bounds.minX, y: bounds.minY), from: mapNode)
        let right = scene.convert(CGPoint(x: bounds.maxX, y: bounds.minY), from: mapNode)
        let top = scene.convert(CGPoint(x: bounds.minX, y: bounds.maxY), from: mapNode)

        let axisU = CGVector(dx: right.x - origin.x, dy: right.y - origin.y)
        let axisV = CGVector(dx: top.x - origin.x, dy: top.y - origin.y)

        func fogDimension(along axis: CGVector) -> Int {
            let texels = (hypot(axis.dx, axis.dy) / gridSize * Self.fogTexelsPerSquare).rounded(.up)
            return min(max(Int(texels), 1), Self.maxFogDimension)
        }

        return MapGeometry(origin: origin,
                           axisU: axisU,
                           axisV: axisV,
                           fogWidth: fogDimension(along: axisU),
                           fogHeight: fogDimension(along: axisV))
    }

    /// Uploads the shadow map of each viewer to the depth texture.
    private func uploadShadowMaps() {
        guard let vision else { return }

        let rowLength = ShadowMap.defaultResolution * 4
        var pixels = [UInt8](repeating: 0, count: rowLength * VisionShader.depthRows)

        for (index, shadowMap) in vision.shadowMaps.enumerated() {
            let packedPixels = shadowMap.packedPixels
            // Each viewer is written to a row and its mirror image, see `VisionShader.depthRows`.
            for row in [index, VisionShader.depthRows - 1 - index] {
                pixels.replaceSubrange(row * rowLength..<(row + 1) * rowLength, with: packedPixels)
            }
        }

        depthTexture.replaceContents(with: pixels)
    }

    /// Draws the walls.
    private func drawWalls() {
        let path = CGMutablePath()
        for wall in walls {
            path.move(to: wall.start)
            path.addLine(to: wall.end)
        }
        wallsNode.path = path
    }
}

extension SKMutableTexture {
    /// Replaces the contents of the texture with RGBA8 pixel data.
    func replaceContents(with pixels: [UInt8]) {
        modifyPixelData(Self.copier(of: pixels))
    }

    /// Returns a block that copies pixel data into a texture.
    ///
    /// The block is formed in a nonisolated context since nothing promises SpriteKit calls it on the main actor.
    private nonisolated static func copier(of pixels: [UInt8]) -> (UnsafeMutableRawPointer?, Int) -> Void {
        { pointer, length in
            guard let pointer else { return }
            pixels.withUnsafeBytes { buffer in
                guard let baseAddress = buffer.baseAddress else { return }
                pointer.copyMemory(from: baseAddress, byteCount: min(length, buffer.count))
            }
        }
    }
}
#endif
