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

        setCamera(position: dungeon.cameraPosition,
                  scale: dungeon.cameraScale,
                  zRotation: dungeon.cameraZRotation)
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

        redrawNodes()
    }

    // MARK: Scene

    func updateScene() {
        print("👨🏼‍💻 updateScene")

        contentFrame = .zero
        for map in dungeon.maps.values {
            let node = updateNode(for: map)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.union(frame)

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame)")
        }

        for token in dungeon.tokens.values {
            let node = updateNode(for: token)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.union(frame)

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame)")
        }

        let removeNodes = children
            .filter {
                if let mapId = $0.mapId, dungeon.maps[mapId] == nil { true }
                else if let tokenId = $0.tokenId, dungeon.tokens[tokenId] == nil { true }
                else { false }
            }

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

        camera?.debugNode("Marker", node: MarkerNode())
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
            camera.scale *= factor
        }

        if let position {
            print("🎥 ← \(position)")
            camera.position = position
        }
        if let vector {
            print("🎥 ← \(camera.position) + \(vector)")
            camera.position += vector
        }

        if let zRotation {
            print("📐 ← \(zRotation)")
            camera.zRotation = zRotation
        }
        if let angle {
            print("📐 ← \(camera.zRotation) + \(angle)")
            camera.zRotation += angle
        }

        dungeon.cameraPosition = camera.position
        print("🎥 \(camera.position)")

        dungeon.cameraScale = camera.scale
        print("📏 \(camera.scale)")

        dungeon.cameraZRotation = camera.zRotation
        print("📐 \(camera.zRotation)")

        updateView()
    }

    /// Redraw camera nodes.
    ///
    /// Call after the camera position, scale, or rotation have been changed to ensure child nodes reflect the changes.
    func redrawNodes() {
        guard let camera else { return }

        for case let node as RedrawableNode in camera.children {
            node.draw()
        }
    }

    // MARK: Grid

    /// Adds a grid node overlaying the given node.
    /// - Parameter node: Node to overlay the grid onto.
    ///
    /// The grid node is added as a child node of the camera, but reflects the bounds of the given node.
    /// When `node` is `nil`, the grid represents the infinite background scrolling grid.
    func addGrid(for node: BoundableNode? = nil) {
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

    // MARK: - Editing

    func setTool(_ tool: Tool?) {
        print("🔨 \(tool.map { String(describing: type(of: $0)) } ?? "nil")")

        self.tool?.cancel(in: self)
        self.tool = tool
    }

    // MARK: Maps

    @discardableResult
    func updateNode(for map: Map) -> SKNode {
        let asset = dungeon.assets[map.assetId]!
        print("🗺️ \(asset.name)")

        let name = map.id
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: SKNode
        if let childNode = childNode(withName: name) {
            node = childNode
        } else {
            print("name = \(name)")

            node = asset.makeNode(name: name)
            node.mapId = map.id
            addChild(node)

            node.zPosition = ZPosition.maps.rawValue
            if let node = node as? BoundableNode {
                addGrid(for: node)

                camera?.debugNode(name, node: ProjectionNode(projecting: node))
                camera?.debugNode(name, node: FrameNode(projecting: node, color: .cyan))
            }
        }

        if let node = node as? BoundableNode {
            if node.position != map.position {
                node.position = map.position
                print("position ← \(node.position)")
            }

            if node.scale != map.scale {
                node.scale = map.scale
                print("scale ← \(node.scale)")
            }

            if node.anchorPoint != map.anchorPoint {
                node.anchorPoint = map.anchorPoint
                print("anchorPoint ← \(node.anchorPoint)")
            }

            if node.zRotation != map.zRotation {
                node.zRotation = map.zRotation
                print("zRotation ← \(node.zRotation)")
            }
        }

        return node
    }

    func node(forMap mapId: Map.ID) -> SKNode? {
        children
            .filter { $0.mapId == mapId }
            .first
    }

    /// Returns the map node at the point in this node’s coordinate system.
    /// - Parameter point: Point in this node’s coordinate system.
    /// - Returns: Map node at that point or `nil` if none was found.
    func map(at point: CGPoint) -> SKNode? {
        nodes(at: point)
            .filter { $0.mapId != nil }
            .first
    }

    /// Change a node's scale and anchor point.
    /// - Parameters:
    ///   - node: Node to change.
    ///   - scale: New scale factor.
    ///   - anchorPoint: New anchor point.
    func gridScale(_ node: BoundableNode, scale: CGSize, anchorPoint: CGPoint) {
        guard let mapId = node.mapId else { return }

        // Before moving anything, save the camera's position in the node coordinate space so we can adjust later.
        let cameraPosition: CGPoint? = if let camera, camera.contains(node) {
            convert(camera.position, to: node)
        } else {
            nil
        }

        // Update the model and immediately update the node so we can convert on its coordinate space.
        let oldMap = dungeon.maps[mapId]!

        undoManager?.registerUndo(withTarget: self) { scene in
            if let node = scene.node(forMap: mapId) as? BoundableNode {
                scene.gridScale(node, scale: oldMap.scale, anchorPoint: oldMap.anchorPoint)
            }
        }
        undoManager?.setActionName("Grid")

        dungeon.maps[mapId]!.scale = scale
        if node.scale != scale {
            node.scale = scale
            print("scale ← \(node.scale)")
        }

        dungeon.maps[mapId]!.anchorPoint = anchorPoint
        if node.anchorPoint != anchorPoint {
            node.anchorPoint = anchorPoint
            print("anchorPoint ← \(node.anchorPoint)")
        }

        // In order to give the illusion that we adjusted the grid, rather than the map, we scale and move the
        // camera too.
        if let cameraPosition {
            // Scaling the camera by the ratio of change in the node scale gives the appearance it didn't change.
            setCamera(scaleBy: .square((node.scale / oldMap.scale).max))

            // Moving the camera is trickier, we know where the camera's position was in node coordinate space, so
            // converting this back should center the camera on the same position as before. But we have to take
            // into account that changing the anchor point changes the zero point of the node's coordinate space.
            setCamera(
                position: convert(cameraPosition, from: node)
                    + (oldMap.anchorPoint - node.anchorPoint) * node.size,
            )
        }
    }

    // MARK: Tokens

    @discardableResult
    func updateNode(for token: Token) -> SKNode {
        let asset = dungeon.assets[token.assetId]!
        print("🧌 \(token.creature!.name!)")

        let name = token.id
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: SKNode
        if let childNode = childNode(withName: name) {
            node = childNode
        } else {
            print("name = \(name)")

            node = asset.makeNode(name: name)
            node.tokenId = token.id
            addChild(node)

            node.zPosition = ZPosition.tokens.rawValue
            if let node = node as? BoundableNode {
                node.anchorPoint = .bottomLeft
            }
        }

        if let node = node as? BoundableNode {
            let size = gridSize * CGFloat(token.creature!.gridSquares)
            if node.size != size {
                node.size = size
                print("size ← \(node.size)")
            }

            if node.position != token.position {
                node.position = token.position
                print("position ← \(node.position)")
            }
        }

        return node
    }

    func node(forToken tokenId: Token.ID) -> SKNode? {
        children
            .filter { $0.tokenId == tokenId }
            .first
    }

    func addToken(id: Token.ID? = nil, for creature: Creature, at position: CGPoint) throws {
        // FIXME: Operates entirely on dungeon, with an UndoManager
        let token = if let id {
            try dungeon.addToken(id: id, for: creature, at: position)
        } else {
            try dungeon.addToken(for: creature, at: position)
        }

        undoManager?.registerUndo(withTarget: self) { scene in
            try? scene.removeToken(token)
        }
        undoManager?.setActionName("Add Token")
    }

    func removeToken(_ token: Token) throws {
        // FIXME: Operates entirely on dungeon, with an UndoManager
        try dungeon.removeToken(token)

        undoManager?.registerUndo(withTarget: self) { scene in
            try? scene.addToken(id: token.id, for: token.creature!, at: token.position)
        }
        undoManager?.setActionName("Add Token")
    }
}
