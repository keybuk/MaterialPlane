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
/// While in the scene, this node applies `VisionShader` to each image map, treats the first few tokens as viewers,
/// and draws a hard-coded set of walls. Everything the model would eventually provide is hard-coded here:
/// - walls and the lit room, see ``walls(gridSize:)`` and ``room(gridSize:)``,
/// - the first token carries a torch (20 ft. bright, 20 ft. more dim), the others have 60 ft. darkvision.
///
/// Both the vision and the fog of war are computed on the GPU. The only data sent each frame is the shadow maps, a
/// few kilobytes per viewer. The fog of war is accumulated by rendering the previous fog plus what is currently seen
/// into a new texture with `SKView.texture(from:)`, whenever a viewer or map moves.
///
/// Assumptions about SpriteKit that the rendering relies on, verified by `VisionSpikeNodeTests`:
/// - `v_tex_coord` (0, 0) is the bottom-left of the sprite, and row 0 of texture data is the bottom row.
/// - `SKMutableTexture` contents are sampled raw, with no color management.
/// - `SKView.texture(from:)` renders a node that isn't in the scene, and doesn't flip it.
final class VisionSpikeNode: SKNode {
    /// Largest fog of war texture dimension, in pixels.
    ///
    /// Accumulating a 4096×2816 fog texture was measured at under 3 ms; four times as many pixels took 15 ms.
    static let maxFogDimension: CGFloat = 4096

    /// Geometry of a map in the scene, and of its fog texture.
    private struct MapGeometry: Equatable {
        /// Scene position of the map's bottom-left corner.
        var origin: CGPoint

        /// Scene vector along the map's bottom edge.
        var axisU: CGVector

        /// Scene vector along the map's left edge.
        var axisV: CGVector

        /// Size of the fog texture, in points of the view it is rendered by.
        var fogSize: CGSize
    }

    /// Uniforms shared by the shaders in `VisionShader`.
    @MainActor
    private final class Uniforms {
        private let origin = SKUniform(name: "u_origin", vectorFloat2: .zero)
        private let axisU = SKUniform(name: "u_axis_u", vectorFloat2: .zero)
        private let axisV = SKUniform(name: "u_axis_v", vectorFloat2: .zero)
        private let ambient = SKUniform(name: "u_ambient", float: 0)
        private let room = SKUniform(name: "u_room", vectorFloat4: .zero)
        private let roomLevel = SKUniform(name: "u_room_level", float: 0)
        private let maxDistance = SKUniform(name: "u_max_distance", float: 0)
        private let bias = SKUniform(name: "u_bias", float: 0)
        private let pixel = SKUniform(name: "u_pixel", float: 1)
        private let depth: SKUniform
        private let viewers: [SKUniform]
        private let lights: [SKUniform]

        init(depthTexture: SKTexture) {
            depth = SKUniform(name: "u_depth", texture: depthTexture)
            viewers = (0..<VisionShader.maxViewers).map {
                SKUniform(name: VisionShader.viewerUniform($0), vectorFloat4: .zero)
            }
            lights = (0..<VisionShader.maxViewers).map {
                SKUniform(name: VisionShader.lightUniform($0), vectorFloat2: .zero)
            }
        }

        /// All of the uniforms.
        var all: [SKUniform] {
            [origin, axisU, axisV, ambient, room, roomLevel, maxDistance, bias, pixel, depth] + viewers + lights
        }

        /// Updates the uniforms.
        /// - Parameter pixel: Distance in the scene across which edges are antialiased.
        func update(geometry: MapGeometry, vision: Vision, maxDistance: CGFloat, pixel: CGFloat) {
            self.pixel.floatValue = Float(pixel)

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
    }

    /// Shaders and fog of war for a single map.
    @MainActor
    private final class MapState {
        var geometry: MapGeometry

        /// Shader that renders the map.
        let shader: SKShader

        private let mapUniforms: Uniforms
        private let fogUniforms: Uniforms

        /// Uniform of the map shader holding the fog of war.
        private let fog: SKUniform

        /// Root of the nodes rendered to accumulate the fog of war; never added to the scene.
        private let fogNode = SKNode()

        /// Sprite drawing the fog of war as it was before accumulating.
        private let previousFogNode: SKSpriteNode

        init(geometry: MapGeometry, mapTextureSize: CGSize, depthTexture: SKTexture) {
            self.geometry = geometry

            mapUniforms = Uniforms(depthTexture: depthTexture)
            fogUniforms = Uniforms(depthTexture: depthTexture)

            // Until fog is first accumulated, nothing is revealed.
            fog = SKUniform(name: "u_fog", texture: SKTexture(data: Data([0, 0, 0, 255]), size: .square(1)))

            var uniforms = mapUniforms.all
            uniforms.append(fog)
            uniforms.append(SKUniform(name: "u_texel",
                                      vectorFloat2: SIMD2(Float(1 / mapTextureSize.width),
                                                          Float(1 / mapTextureSize.height))))
            shader = SKShader(source: VisionShader.mapSource, uniforms: uniforms)

            // The fog is accumulated by drawing what is currently seen, in white, additively over the previous fog.
            previousFogNode = SKSpriteNode(color: .black, size: geometry.fogSize)
            fogNode.addChild(previousFogNode)

            // A point is at least half a fog texel in each direction, whatever scale the view renders at.
            var seenUniforms = fogUniforms.all
            seenUniforms.append(SKUniform(name: "u_fog_texel",
                                          vectorFloat2: SIMD2(Float(1 / geometry.fogSize.width),
                                                              Float(1 / geometry.fogSize.height))))
            let seenNode = SKSpriteNode(color: .white, size: geometry.fogSize)
            seenNode.blendMode = .add
            seenNode.shader = SKShader(source: VisionShader.fogSource, uniforms: seenUniforms)
            fogNode.addChild(seenNode)
        }

        /// Updates the shader uniforms.
        /// - Parameter pixel: Size of a screen pixel in the scene.
        func update(geometry: MapGeometry, vision: Vision, maxDistance: CGFloat, pixel: CGFloat) {
            self.geometry = geometry
            mapUniforms.update(geometry: geometry, vision: vision, maxDistance: maxDistance, pixel: pixel)

            // The fog of war isn't antialiased: it is thresholded, and kept inside the vision by other means.
            fogUniforms.update(geometry: geometry, vision: vision, maxDistance: maxDistance, pixel: 0.001)
        }

        /// Adds what the viewers can currently see to the fog of war.
        /// - Parameter view: View used to render the fog of war.
        func accumulateFog(in view: SKView) {
            guard let texture = view.texture(from: fogNode) else { return }
            texture.filteringMode = .linear

            previousFogNode.texture = texture
            fog.textureValue = texture
        }
    }

    /// Texture of packed shadow maps, one viewer after another; see `VisionShader.depthRow(forViewer:row:)`.
    private let depthTexture: SKMutableTexture

    /// Shape node drawing the walls.
    private let wallsNode = SKShapeNode()

    private var walls: [Wall] = []
    private var vision: Vision?
    private var mapStates: [Dungeon.Key: MapState] = [:]

    override init() {
        depthTexture = SKMutableTexture(size: CGSize(width: ShadowMap.defaultResolution,
                                                     height: VisionShader.depthRows))
        // Values are packed across three channels, so they must never be interpolated.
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
                            // Walls are lines, so vision stops exactly at them. A map whose walls are drawn with
                            // thickness would want a bias, or better a wall thickness, to reveal the wall artwork.
                            bias: 0,
                            maxDistance: maxDistance)
            uploadShadowMaps()
        }
        guard let vision else { return }

        // Edges are antialiased across one screen pixel, the size of which in the scene depends on the camera.
        let pixel = scene.cameraNode.xScale / (scene.view?.window?.backingScaleFactor ?? 1)

        for mapNode in scene.childNodes(withType: MapNode.self) {
            // Video maps would need wrapping in an SKEffectNode to take a shader; not handled by the spike.
            guard let spriteNode = mapNode.spriteNode,
                  let mapTexture = spriteNode.texture else { continue }

            let geometry = geometry(of: mapNode, in: scene, mapTextureSize: mapTexture.size())

            // The fog is discarded if its texture changes size; a real implementation would resample it.
            let state: MapState
            var geometryDidChange = true
            if let existingState = mapStates[mapNode.key], existingState.geometry.fogSize == geometry.fogSize {
                state = existingState
                geometryDidChange = existingState.geometry != geometry
            } else {
                state = MapState(geometry: geometry, mapTextureSize: mapTexture.size(), depthTexture: depthTexture)
                mapStates[mapNode.key] = state
            }

            state.update(geometry: geometry, vision: vision, maxDistance: maxDistance, pixel: pixel)
            if spriteNode.shader !== state.shader {
                spriteNode.shader = state.shader
            }

            if viewersDidChange || geometryDidChange, let view = scene.view {
                state.accumulateFog(in: view)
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
    private func geometry(of mapNode: MapNode, in scene: DungeonScene, mapTextureSize: CGSize) -> MapGeometry {
        let bounds = mapNode.bounds
        let origin = scene.convert(CGPoint(x: bounds.minX, y: bounds.minY), from: mapNode)
        let right = scene.convert(CGPoint(x: bounds.maxX, y: bounds.minY), from: mapNode)
        let top = scene.convert(CGPoint(x: bounds.minX, y: bounds.maxY), from: mapNode)

        // The fog has a texel for each pixel of the map, up to the largest size that's quick to accumulate. The
        // view renders textures at the scale of its window, so the size in points is smaller by that factor.
        let pixelScale = min(1, Self.maxFogDimension / max(mapTextureSize.width, mapTextureSize.height, 1))
        let viewScale = scene.view?.window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 1
        let fogSize = CGSize(width: max(1, (mapTextureSize.width * pixelScale / viewScale).rounded(.up)),
                             height: max(1, (mapTextureSize.height * pixelScale / viewScale).rounded(.up)))

        return MapGeometry(origin: origin,
                           axisU: CGVector(dx: right.x - origin.x, dy: right.y - origin.y),
                           axisV: CGVector(dx: top.x - origin.x, dy: top.y - origin.y),
                           fogSize: fogSize)
    }

    /// Uploads the shadow map of each viewer to the depth texture.
    private func uploadShadowMaps() {
        guard let vision else { return }

        // Each viewer's packed shadow map follows the last, see `VisionShader.depthRow(forViewer:row:)`.
        var pixels: [UInt8] = []
        pixels.reserveCapacity(ShadowMap.defaultResolution * VisionShader.depthRows * 4)
        for shadowMap in vision.shadowMaps {
            pixels += shadowMap.packedPixels()
        }
        pixels += [UInt8](repeating: 0, count: ShadowMap.defaultResolution * VisionShader.depthRows * 4 - pixels.count)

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
    private nonisolated static func copier(of pixels: [UInt8]) -> @Sendable (UnsafeMutableRawPointer?, Int) -> Void {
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
