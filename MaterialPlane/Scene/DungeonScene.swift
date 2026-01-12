//
//  DungeonScene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import FifthEdition
import OrderedCollections
import SpriteKit

class DungeonScene: SKScene {
    let dungeon: Dungeon

    var sceneDelegate: DungeonSceneDelegate?

    /// Size of the grid in this node's coordinate system.
    ///
    /// Each grid square represents a 5 ft square.
    let gridSize = CGSize.square(50)

    /// Size of a grid square when rendered to the display.
    ///
    /// Assuming 72 dpi means 5 ft square per inch.
    let displaySize = CGSize.square(72)

    /// Factor to change the camera scale when zooming in and out.
    let zoomScaleFactor = CGSize.square(0.75)

    /// Safe area insets received from SwiftUI.
    var safeAreaInsets = NSDirectionalEdgeInsetsZero

    /// Safe area in camera coordinates.
    var safeArea = CGRect.zero

    /// Area within we fit the scene in camera coordinates.
    var fittedArea = CGRect.zero

    /// Calculated frame containing the contents of the scene.
    var contentFrame = CGRect.zero

    /// Camera position that will center `contentFrame` within `fittedArea`.
    var fittedPosition = CGPoint.zero

    /// Camera scale that will fit `contentFrame` within `fittedArea`.
    var fittedScale = CGSize.zero

    /// Active editing tool.
    ///
    /// The active editing tool receives events, and makes modifications to the scene.
    var tool: (any Tool)?

    /// Z positions assigned to nodes.
    enum ZPosition: CGFloat {
        case holoGrid
        case maps
        case mapGrids
        case tokens
    }

    init(dungeon: Dungeon, size: CGSize = .zero) {
        self.dungeon = dungeon

        super.init(size: size)
    }

    override var undoManager: UndoManager? {
        view?.undoManager
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Lifecycle

    override func sceneDidLoad() {
        print("🪟 sceneDidLoad")
        addCamera()

        setCamera(position: dungeon.camera.position,
                  scale: dungeon.camera.scale,
                  zRotation: dungeon.camera.zRotation)
    }

    override func didMove(to view: SKView) {
        print("🪟 didMove(to:)")
        scaleMode = .resizeFill

        // Update the size from the view, triggering didChangeSize()
        size = view.frame.size
        print("size ← \(view.frame.size)")
    }

    override func didChangeSize(_: CGSize) {
        print("🪟 didChangeSize")
        print("size = \(size)")

        updateView()
    }

    func didChangeInsets(_ insets: NSDirectionalEdgeInsets) {
        print("🪟 didChangeInsets")

        safeAreaInsets = insets
        print("safeAreaInsets ← \(insets)")

        updateView()
    }

    func updateView() {
        print("🪟 updateView")
        print("size = \(size)")
        print("safeAreaInsets = \(safeAreaInsets)")
        print("contentFrame = \(contentFrame)")

        // Ideally we'd use the safe area for fitting content, with the camera center in the center of the safe area,
        // rather than the view. Unfortunately it doesn't seem that there's any way to get SpriteKit to do that, the
        // camera is fixed at the view center.
        safeArea = CGRect(origin: .zero, size: size).insetBy(safeAreaInsets)
        fittedArea = CGRect(origin: .zero, size: size).insetBy(safeAreaInsets.centered)

        print("safeArea ← \(safeArea)")
        print("fittedArea ← \(fittedArea)")

        fittedScale = .square((contentFrame.size / fittedArea.size).max)
        print("fittedScale ← \(fittedScale)")

        fittedPosition = CGPoint(x: contentFrame.midX, y: contentFrame.midY)
        print("fittedPosition ← \(fittedPosition)")

        if let camera {
            let isActualSize = camera.scale.isAlmostEqual(to: gridSize / displaySize, tolerance: 0.01)
            let isFitted = camera.scale.isAlmostEqual(to: fittedScale, tolerance: 0.01)
                && camera.position.isAlmostEqual(to: fittedPosition, tolerance: 0.01)

            sceneDelegate?.didChangeCamera(isActualSize: isActualSize, isFitted: isFitted)
        }

        drawGrids()
    }

    // MARK: Scene

    func updateScene() {
        print("👨🏼‍💻 updateScene")

        contentFrame = .zero
        for map in dungeon.maps.values {
            let node = updateNode(for: map)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.union(node.calculateAccumulatedFrame())

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame)")
        }

        for token in dungeon.tokens.values {
            let node = updateNode(for: token)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.union(node.calculateAccumulatedFrame())

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame)")
        }

        let removeNodes = children
            .compactMap { $0 as? AssetNode }
            .filter { dungeon.assets[$0.assetId!] == nil }

        for node in removeNodes {
            if let grid = grid(for: node) {
                grid.removeFromParent()
            }
        }

        removeChildren(in: removeNodes)

        // Transform contentFrame to give a frame in the rotated camera space that fits the scene.
        if let camera {
            let transform = CGAffineTransform.identity
                .translatedBy(x: contentFrame.midX, y: contentFrame.midY)
                .rotated(by: -camera.zRotation)
                .translatedBy(x: -contentFrame.midX, y: -contentFrame.midY)

            contentFrame = contentFrame.applying(transform)
            print("contentFrame ← \(contentFrame)")
        }

        updateView()
    }

    // MARK: Camera

    /// Adds the camera node to the scene.
    func addCamera() {
        let cameraNode = SKCameraNode()
        cameraNode.scale = gridSize / displaySize
        addChild(cameraNode)
        camera = cameraNode

        addGrid()
    }

    /// Set camera parameters.
    /// - Parameters:
    ///   - position: New position for the camera, or `nil` to leave unchanged.
    ///   - moveBy: Vector to move the camera position by, or `nil` to leave unchanged.
    ///   - scale: New scale for the camera, or `nil` to leave unchanged.
    ///   - scaleBy: Factor to scale the camera by, or `nil` to leave unchanged.
    ///   - zRotation: New rotation for the camera, or `nil` to leave unchanged.
    ///   - rotateBy: Angle to rotate the camera by, or `nil` to leave unchanged.
    ///
    /// Parameters are applied in argument order.
    /// Updates view state after call.
    func setCamera(position: CGPoint? = nil,
                   moveBy vector: CGSize? = nil,
                   scale: CGSize? = nil,
                   scaleBy factor: CGSize? = nil,
                   zRotation: CGFloat? = nil,
                   rotateBy angle: CGFloat? = nil)
    {
        guard let camera else { return }

        if let scale, scale.min > 0 {
            print("📏 ← \(scale)")
            camera.scale = scale
        }
        if let factor, factor.min > 0 {
            print("📏 ← \(camera.scale) * \(factor)")
            camera.scale = camera.scale * factor
        }

        if let position {
            print("🎥 ← \(position)")
            camera.position = position
        }
        if let vector {
            print("🎥 ← \(camera.position) + \(vector)")
            camera.position = camera.position + vector
        }

        if let zRotation {
            print("📐 ← \(zRotation)")
            camera.zRotation = zRotation
        }
        if let angle {
            print("📐 ← \(camera.zRotation) + \(angle)")
            camera.zRotation += angle
        }

        dungeon.camera.position = camera.position
        print("🎥 \(camera.position)")

        dungeon.camera.scale = camera.scale
        print("📏 \(camera.scale)")

        dungeon.camera.zRotation = camera.zRotation
        print("📐 \(camera.zRotation)")

        updateView()
    }

    // MARK: Grid

    /// Snaps a point from the coordinate system of another node in the node tree to the grid of this node.
    /// - Parameters:
    ///   - point: A point in the other node's coordinate system.
    ///   - node: Another node in the same node tree as this node.
    ///   - multiple: Multiple of grid size to snap to (defaults to 1).
    /// - Returns: The nearest (towards zero) grid intersection point in this node's coordinate system.
    func snapToGrid(_ point: CGPoint, from node: SKNode, multiple: CGFloat = 1)
        -> CGPoint
    {
        let point = node.convert(point, to: self)
        return point - point.truncatingRemainder(dividingBy: gridSize * multiple)
    }

    /// Adds a grid node overlaying the given node.
    /// - Parameter node: Node to overlay the grid onto.
    ///
    /// The grid node is added as a child node of the camera, but reflects the bounds of the given node.
    /// When `node` is `nil`, the grid represents the infinite background scrolling grid.
    func addGrid(for node: SKNode? = nil) {
        guard let camera else { return }

        let grid = GridNode(overlaying: node)
        if node != nil {
            grid.strokeColor = GridNode.overlayColor
            grid.zPosition = ZPosition.mapGrids.rawValue
        } else {
            grid.strokeColor = GridNode.holodeckColor
            grid.zPosition = ZPosition.holoGrid.rawValue
        }
        camera.addChild(grid)

        grid.draw()
    }

    /// Returns the grid node overlaying the given node,
    /// - Parameter node: Node the grid node is overlaying.
    /// - Returns: Grid node that overlays the given node, or `nil` if none exists.
    func grid(for node: SKNode) -> GridNode? {
        guard let camera else { return nil }

        return camera.children
            .compactMap { $0 as? GridNode }
            .filter { $0.node == node }
            .first
    }

    /// Draw grids.
    ///
    /// Call after the camera position, scale, or rotation have been changed to ensure grids reflect the changes.
    func drawGrids() {
        guard let camera else { return }

        for node in camera.children {
            if let grid = node as? GridNode {
                grid.draw()
            }
        }
    }

    // MARK: Editing

    func setTool(_ tool: Tool?) {
        print("🔨 \(tool.map { String(describing: type(of: $0)) } ?? "nil")")

        self.tool?.cancel(in: self)
        self.tool = tool
    }

    // MARK: - Nodes

    @discardableResult
    func updateNode(for map: Map) -> AssetNode {
        let asset = dungeon.assets[map.assetId!]!
        print("🗺️ \(asset.path)")

        let node: AssetNode
        if let childNode = childNode(withName: asset.nodeName) as? AssetNode {
            node = childNode
        } else {
            print("name = \(asset.nodeName)")

            node = asset.makeNode()
            node.mapId = map.id
            addChild(node)

            node.zPosition = ZPosition.maps.rawValue
            addGrid(for: node)

            node.addChild(DebugNode(.red))
        }

        updateNode(node, from: map.node)

        return node
    }

    @discardableResult
    func updateNode(for token: Token) -> AssetNode {
        let asset = dungeon.assets[token.assetId!]!
        print("🧌 \(token.creature!.name!)")

        let node: AssetNode
        if let childNode = childNode(withName: asset.nodeName) as? AssetNode {
            node = childNode
        } else {
            print("name = \(asset.nodeName)")

            node = asset.makeNode()
            node.tokenId = token.id
            addChild(node)

            node.zPosition = ZPosition.tokens.rawValue
        }

        let size = gridSize * CGFloat(token.creature!.gridSquares)
        if node.size != size {
            node.size = size
            print("size ← \(node.size)")
        }

        updateNode(node, from: token.node)

        return node
    }

    func updateNode(_ node: AssetNode, from model: Node) {
        if node.position != model.position {
            node.position = model.position
            print("scale ← \(node.scale)")
        }

        if node.scale != model.scale {
            node.scale = model.scale
            print("scale ← \(node.scale)")
        }

        if node.anchorPoint != model.anchorPoint! {
            node.anchorPoint = model.anchorPoint!
            print("anchorPoint ← \(node.anchorPoint)")
        }

        if node.zRotation != model.zRotation {
            node.zRotation = model.zRotation
            print("zRotation ← \(node.zRotation)")
        }
    }

    func node(forMap mapId: Map.ID) -> AssetNode? {
        children
            .compactMap { $0 as? AssetNode }
            .filter { $0.mapId == mapId }
            .first
    }

    func node(forToken tokenId: Token.ID) -> AssetNode? {
        children
            .compactMap { $0 as? AssetNode }
            .filter { $0.tokenId == tokenId }
            .first
    }

    /// Returns the map node at the point in this node’s coordinate system.
    /// - Parameter point: Point in this node’s coordinate system.
    /// - Returns: Map node at that point or `nil` if none was found.
    func map(at point: CGPoint) -> SKNode? {
        nodes(at: point)
            .compactMap { $0 as? AssetNode }
            .filter { $0.mapId != nil }
            .first
    }

    /// Change a map's scale and anchor point.
    /// - Parameters:
    ///   - node: Map node to change..
    ///   - scale: New scale factor.
    ///   - anchorPoint: New anchor point.
    func setMap(_ node: SKNode, scale: CGSize, anchorPoint: CGPoint) {
        guard let node = node as? AssetNode,
              let mapId = node.mapId else { return }

        // Before moving anything, save the camera's position in the node coordinate space so we can adjust later.
        let cameraPosition: CGPoint? = if let camera, camera.contains(node) {
            convert(camera.position, to: node)
        } else {
            nil
        }

        // Update the model and immediately update the node so we can convert on its coordinate space.
        let oldNode = dungeon.maps[mapId]!.node

        undoManager?.registerUndo(withTarget: self) { scene in
            let node = scene.node(forMap: mapId)!
            scene.setMap(node, scale: oldNode.scale, anchorPoint: oldNode.anchorPoint!)
        }
        undoManager?.setActionName("Grid")

        var newNode = oldNode
        newNode.scale = scale
        newNode.anchorPoint = anchorPoint
        dungeon.maps[mapId]!.node = newNode

        updateNode(node, from: newNode)

        // In order to give the illusion that we adjusted the grid, rather than the map, we scale and move the
        // camera too.
        if let cameraPosition {
            // Scaling the camera by the ratio of change in the node scale gives the appearance it didn't change.
            setCamera(scaleBy: .square((node.scale / oldNode.scale).max))

            // Moving the camera is trickier, we know where the camera's position was in node coordinate space, so
            // converting this back should center the camera on the same position as before. But we have to take
            // into account that changing the anchor point changes the zero point of the node's coordinate space.
            setCamera(
                position: convert(cameraPosition, from: node)
                    + (oldNode.anchorPoint! - node.anchorPoint) * node.size,
            )
        }
    }
}
