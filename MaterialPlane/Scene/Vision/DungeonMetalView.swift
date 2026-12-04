//
//  DungeonMetalView.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

#if DEBUG
import MetalKit
import SpriteKit

/// Spike of drawing a dungeon scene with Metal, with vision and fog of war.
///
/// This view is placed inside a `DungeonSceneView`, covering it, while that view is paused. Each frame it:
/// 1. updates the scene, which the paused view no longer does,
/// 2. renders the vision of any map whose viewers or position changed, with a `VisionRenderer`,
/// 3. draws the maps and grids with a `MapCompositor`,
/// 4. draws the rest of the scene over them with `SKRenderer`: tokens, selection, and so on.
///
/// The scene stays presented in the `DungeonSceneView`, which goes on receiving every event, since the scene and its
/// nodes rely on that view for events and for converting coordinates. This view takes no events of its own.
///
/// Everything the model would eventually provide is hard-coded, as in `VisionSpikeNode`: the walls and lit room are
/// those of that node, the first token carries a torch, and the others have darkvision.
final class DungeonMetalView: MTKView {
    /// Largest dimension of the vision textures of a map, in pixels.
    static let maxVisionDimension: CGFloat = 4096

    /// What the vision of a map was last rendered from.
    private struct VisionInputs: Equatable {
        var viewers: [Viewer]
        var geometry: VisionRenderer.Geometry
    }

    /// Textures of a single map.
    @MainActor
    private final class MapState {
        /// Image of the map.
        let texture: MTLTexture

        let vision: VisionRenderer

        /// What the vision was last rendered from, or `nil` if it hasn't been.
        var inputs: VisionInputs?

        init(texture: MTLTexture, vision: VisionRenderer) {
            self.texture = texture
            self.vision = vision
        }
    }

    let dungeonScene: DungeonScene

    private let sceneRenderer: SKRenderer
    private let compositor: MapCompositor
    private let commandQueue: MTLCommandQueue
    private let textureLoader: MTKTextureLoader

    /// Color drawn behind the maps, in place of the background of the scene.
    private let backgroundColor: MTLClearColor

    private var mapStates: [Dungeon.Key: MapState] = [:]

    /// Shape node drawing the walls, added to the scene.
    private let wallsNode = SKShapeNode()
    private var walls: [Wall] = []

    /// - Parameters:
    ///   - frame: Frame of the view.
    ///   - device: Device to draw with.
    ///   - scene: Scene to draw, which must remain presented in the view this is placed inside.
    ///   - backgroundColor: Color to draw behind the maps.
    init(frame: CGRect, device: MTLDevice, scene: DungeonScene, backgroundColor: NSColor) throws {
        dungeonScene = scene

        sceneRenderer = SKRenderer(device: device)
        sceneRenderer.scene = scene
        compositor = try MapCompositor(device: device, pixelFormat: .bgra8Unorm)
        guard let commandQueue = device.makeCommandQueue() else {
            throw VisionRenderer.Failure.unavailable("command queue")
        }
        self.commandQueue = commandQueue
        textureLoader = MTKTextureLoader(device: device)

        let color = backgroundColor.usingColorSpace(.sRGB) ?? .black
        self.backgroundColor = MTLClearColor(red: color.redComponent,
                                             green: color.greenComponent,
                                             blue: color.blueComponent,
                                             alpha: 1)

        super.init(frame: frame, device: device)

        colorPixelFormat = .bgra8Unorm
        // SpriteKit needs a depth and stencil buffer for crop nodes.
        depthStencilPixelFormat = .depth32Float_stencil8
        clearDepth = 1
        (layer as? CAMetalLayer)?.colorspace = CGColorSpace(name: CGColorSpace.sRGB)

        wallsNode.strokeColor = .systemRed
        wallsNode.lineWidth = 3
        wallsNode.zPosition = DungeonScene.ZPosition.debug.rawValue
        scene.addChild(wallsNode)
    }

    @available(*, unavailable)
    required init(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    /// Returns the scene to how it was before this view drew it.
    func restoreScene() {
        wallsNode.removeFromParent()
        for mapNode in dungeonScene.childNodes(withType: MapNode.self) {
            mapNode.spriteNode?.isHidden = false
        }
        for case let gridNode as GridNode in dungeonScene.cameraNode.children {
            gridNode.isHidden = false
        }
    }

    // Events all go to the view this is placed inside.
    override func hitTest(_: NSPoint) -> NSView? {
        nil
    }

    override func draw(_: NSRect) {
        do {
            try renderFrame()
        } catch {
            print("🛑 Metal rendering failed: \(error)")
        }
    }

    /// Updates the scene and the vision of its maps, then draws a frame if there is a drawable to draw to.
    func renderFrame() throws {
        let scene = dungeonScene

        // The paused view no longer resizes or updates the scene.
        if bounds.size != .zero, scene.size != bounds.size {
            scene.size = bounds.size
        }
        sceneRenderer.update(atTime: CACurrentMediaTime())

        // Grids are drawn here, not by SpriteKit, other than one being drawn out with the grid tool.
        for case let gridNode as GridNode in scene.cameraNode.children {
            gridNode.isHidden = gridNode.rect == nil
        }

        let gridSize = scene.dungeon.gridSize.width
        if walls.isEmpty {
            walls = VisionSpikeNode.walls(gridSize: gridSize)
            let path = CGMutablePath()
            for wall in walls {
                path.move(to: wall.start)
                path.addLine(to: wall.end)
            }
            wallsNode.path = path
        }

        // Token node positions are used rather than the model so that vision follows a token as it is dragged.
        let viewers = scene.childNodes(withType: TokenNode.self)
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

        // Render the vision of each map whose viewers or position changed.
        var maps: [(state: MapState, geometry: VisionRenderer.Geometry, drawsGrid: Bool)] = []
        for mapNode in scene.childNodes(withType: MapNode.self) {
            // Video maps aren't handled by the spike.
            guard let spriteNode = mapNode.spriteNode,
                  let state = try mapState(for: mapNode, spriteNode: spriteNode) else { continue }

            // The map is drawn here, not by SpriteKit.
            spriteNode.isHidden = true

            let bounds = mapNode.bounds
            let origin = scene.convert(CGPoint(x: bounds.minX, y: bounds.minY), from: mapNode)
            let right = scene.convert(CGPoint(x: bounds.maxX, y: bounds.minY), from: mapNode)
            let top = scene.convert(CGPoint(x: bounds.minX, y: bounds.maxY), from: mapNode)
            let geometry = VisionRenderer.Geometry(origin: origin,
                                                   axisU: CGVector(dx: right.x - origin.x, dy: right.y - origin.y),
                                                   axisV: CGVector(dx: top.x - origin.x, dy: top.y - origin.y))

            let inputs = VisionInputs(viewers: viewers, geometry: geometry)
            if state.inputs != inputs {
                try state.vision.render(ambient: .darkness,
                                        room: VisionSpikeNode.room(gridSize: gridSize),
                                        viewers: viewers,
                                        walls: walls,
                                        geometry: geometry)
                state.inputs = inputs
            }

            let drawsGrid = scene.gridNode(for: mapNode).map { $0.rect == nil } ?? false
            maps.append((state, geometry, drawsGrid))
        }

        // The scene and vision are kept up to date even when there is nothing to draw to, such as while the
        // window is off screen.
        guard let drawable = currentDrawable,
              let scenePass = currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer() else { return }

        // Draw the maps.
        let mapPass = MTLRenderPassDescriptor()
        guard let mapColor = mapPass.colorAttachments[0] else { return }
        mapColor.texture = drawable.texture
        mapColor.loadAction = .clear
        mapColor.clearColor = backgroundColor
        mapColor.storeAction = .store

        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: mapPass) else { return }
        encoder.label = "Maps"
        let camera = MapCompositor.Camera(sceneSize: scene.size,
                                          position: scene.cameraNode.position,
                                          scale: CGSize(width: scene.cameraNode.xScale,
                                                        height: scene.cameraNode.yScale),
                                          rotation: scene.cameraNode.zRotation)
        let pixelsPerPoint = bounds.width > 0 ? drawableSize.width / bounds.width : 1

        // The background grid is behind the maps, and covers the view.
        if scene.role == .dungeonMaster,
           let grid = MapCompositor.Grid(gridSize: scene.dungeon.gridSize,
                                         cameraScale: camera.scale,
                                         pixelsPerPoint: pixelsPerPoint,
                                         color: .sceneGrid)
        {
            let halfWidth = scene.size.width / 2, halfHeight = scene.size.height / 2
            let origin = scene.convert(CGPoint(x: -halfWidth, y: -halfHeight), from: scene.cameraNode)
            let right = scene.convert(CGPoint(x: halfWidth, y: -halfHeight), from: scene.cameraNode)
            let top = scene.convert(CGPoint(x: -halfWidth, y: halfHeight), from: scene.cameraNode)
            let view = VisionRenderer.Geometry(origin: origin,
                                               axisU: CGVector(dx: right.x - origin.x, dy: right.y - origin.y),
                                               axisV: CGVector(dx: top.x - origin.x, dy: top.y - origin.y))
            compositor.draw(grid: grid, over: view, camera: camera, pixelsPerPoint: pixelsPerPoint, on: encoder)
        }

        // Each map has its grid drawn over it, whatever is seen of the map.
        let mapGrid = MapCompositor.Grid(gridSize: scene.dungeon.gridSize,
                                         cameraScale: camera.scale,
                                         pixelsPerPoint: pixelsPerPoint,
                                         color: .mapGrid)
        for map in maps {
            compositor.draw(map: map.state.texture,
                            sight: map.state.vision.sightTexture,
                            fog: map.state.vision.fogTexture,
                            geometry: map.geometry,
                            camera: camera,
                            on: encoder)

            if map.drawsGrid, let mapGrid {
                compositor.draw(grid: mapGrid,
                                over: map.geometry,
                                camera: camera,
                                pixelsPerPoint: pixelsPerPoint,
                                on: encoder)
            }
        }
        encoder.endEncoding()

        // Draw the rest of the scene over the maps.
        scenePass.colorAttachments[0]?.loadAction = .load
        sceneRenderer.render(withViewport: CGRect(origin: .zero, size: drawableSize),
                             commandBuffer: commandBuffer,
                             renderPassDescriptor: scenePass)

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    /// Returns the textures of a map, creating them the first time.
    private func mapState(for mapNode: MapNode, spriteNode: SKSpriteNode) throws -> MapState? {
        if let state = mapStates[mapNode.key] {
            return state
        }
        guard let device, let image = spriteNode.texture?.cgImage() else { return nil }

        // The colors of the image are passed through as they are, as SpriteKit does; mipmaps keep the map from
        // shimmering when zoomed out.
        let texture = try textureLoader.newTexture(cgImage: image, options: [
            .SRGB: false,
            .generateMipmaps: true,
        ])

        // The vision has a texel for each pixel of the map, up to the largest size.
        let scale = min(1, Self.maxVisionDimension / CGFloat(max(texture.width, texture.height)))
        let vision = try VisionRenderer(device: device,
                                        width: max(1, Int(CGFloat(texture.width) * scale)),
                                        height: max(1, Int(CGFloat(texture.height) * scale)))

        let state = MapState(texture: texture, vision: vision)
        mapStates[mapNode.key] = state
        return state
    }
}
#endif
