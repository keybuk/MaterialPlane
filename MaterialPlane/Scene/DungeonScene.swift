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

    /// Size of a grid square when rendered to the display.
    private var displaySize = CGSize.square(72)

    /// Safe area insets received from SwiftUI.
    private var safeAreaInsets = NSDirectionalEdgeInsetsZero

    /// Safe area in camera coordinates.
    private var safeArea = CGRect.zero

    /// Area within we fit the scene in camera coordinates.
    private var fittedArea = CGRect.zero

    /// Calculated frame containing the contents of the scene.
    private var contentFrame = CGRect.zero

    /// Camera position that will center `contentFrame` within `fittedArea`.
    private var fittedPosition = CGPoint.zero

    /// Camera scale that will fit `contentFrame` within `fittedArea`.
    private var fittedScale = CGSize.zero

    /// Camera scale that matches ``displaySize`` to the dungeon ``gridSize``.
    private var actualSizeScale = CGSize.square(1)

    /// Returns whether a camera change has occurred.
    private var cameraDidChange = false

    /// Time interval last camera change occurred.
    private var cameraChangeTime: TimeInterval?

    /// Selected editing tool.
    private var selectedTool: ToolSelection?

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
        guard safeAreaInsets != insets else { return }
        print("🪟 didChangeInsets")

        safeAreaInsets = insets
        print("safeAreaInsets ← \(insets)")

        updateView()
    }

    func setDisplaySize(_ size: CGSize) {
        guard displaySize != size else { return }
        print("🪟 setDisplaySize")

        // Only use a non-square grid if the screen is truly non-square.
        if size.width.isAlmostEqual(to: size.height, tolerance: 2.0) {
            displaySize = size.constrainedToSquare
        } else {
            displaySize = size
        }

        print("displaySize ← \(displaySize)")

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

        var viewDidChange = false
        let fittedScale = CGSize.square((contentFrame.size / fittedArea.size).max)
        if !self.fittedScale.isAlmostEqual(to: fittedScale) {
            self.fittedScale = fittedScale
            print("fittedScale ← \(fittedScale)")
            viewDidChange = true
        }

        let fittedPosition = CGPoint(x: contentFrame.midX, y: contentFrame.midY)
        if !self.fittedPosition.isAlmostEqual(to: fittedPosition) {
            self.fittedPosition = fittedPosition
            print("fittedPosition ← \(fittedPosition)")
            viewDidChange = true
        }

        let actualSizeScale = dungeon.gridSize / displaySize
        if !self.actualSizeScale.isAlmostEqual(to: actualSizeScale) {
            // Update camera if at 1:1 scale.
            if let camera, camera.scale.isAlmostEqual(to: self.actualSizeScale) {
                setCamera(scale: actualSizeScale)
            }

            self.actualSizeScale = actualSizeScale
            print("actualSizeScale ← \(actualSizeScale)")
            viewDidChange = true
        }

        if viewDidChange {
            print("👷🏻‍♂️ viewDidChange")
            sceneDelegate?.viewDidChange(fittedPosition: fittedPosition,
                                         fittedScale: fittedScale,
                                         actualSizeScale: actualSizeScale)
        }

        redrawNodes()
    }

    override func update(_ timeInterval: TimeInterval) {
        // Call the delegate method once we have an update without a camera change, otherwise we overwhelm
        // SwiftUI with updates.
        if cameraDidChange {
            if cameraChangeTime == nil {
                cameraChangeTime = timeInterval
            }
            cameraDidChange = false
        } else if cameraChangeTime != nil, let camera {
            print("👷🏻‍♂️ cameraDidChange")
            sceneDelegate?.cameraDidChange(position: camera.position,
                                           scale: camera.scale,
                                           zRotation: camera.zRotation)
            cameraChangeTime = nil
        }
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

        let removedMapNodes = children
            .compactMap { $0 as? MapNode }
            .filter { dungeon.maps[$0.mapId] == nil }
        removeChildren(in: removedMapNodes)

        for mapNode in removedMapNodes {
            if let grid = grid(for: mapNode) {
                grid.removeFromParent()
            }
        }

        for token in dungeon.tokens.values {
            let node = updateNode(for: token)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.union(frame)
        }

        let removedTokenNodes = children
            .compactMap { $0 as? TokenNode }
            .filter { dungeon.tokens[$0.tokenId] == nil }
        removeChildren(in: removedTokenNodes)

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
        cameraNode.scale = dungeon.gridSize / displaySize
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
    ///   - coalesceUpdates: Set to `true` to coalesce multiple camera updates to one delegate call.
    ///
    /// Parameters are applied in argument order.
    func setCamera(position: CGPoint? = nil,
                   moveBy vector: CGSize? = nil,
                   scale: CGSize? = nil,
                   scaleBy factor: CGSize? = nil,
                   zRotation: CGFloat? = nil,
                   rotateBy angle: CGFloat? = nil,
                   coalesceUpdates: Bool = false)
    {
        guard let camera else { return }

        if let scale, scale.min > 0, !camera.scale.isAlmostEqual(to: scale) {
            camera.scale = scale
            print("📏 ← \(camera.scale)")
            cameraDidChange = true
        }

        if let factor, factor.min > 0, !camera.scale.isAlmostEqual(to: camera.scale * factor) {
            camera.scale *= factor
            print("📏 ← \(camera.scale) = \(camera.scale / factor) * \(factor)")
            cameraDidChange = true
        }

        if let position, !camera.position.isAlmostEqual(to: position) {
            camera.position = position
            print("🎥 ← \(camera.position)")
            cameraDidChange = true
        }

        if let vector, !camera.position.isAlmostEqual(to: camera.position + vector) {
            camera.position += vector
            print("🎥 ← \(camera.position) = \(camera.position - vector) + \(vector)")
            cameraDidChange = true
        }

        if let zRotation, !camera.zRotation.isAlmostEqual(to: zRotation) {
            camera.zRotation = zRotation
            print("📐 ← \(camera.zRotation)")
            cameraDidChange = true
        }

        if let angle, !camera.zRotation.isAlmostEqual(to: camera.zRotation + angle) {
            camera.zRotation += angle
            print("📐 ← \(camera.zRotation) = \(camera.zRotation - angle) + \(angle)")
            cameraDidChange = true
        }

        if cameraDidChange {
            redrawNodes()

            if !coalesceUpdates {
                print("👷🏻‍♂️ cameraDidChange")
                sceneDelegate?.cameraDidChange(position: camera.position,
                                               scale: camera.scale,
                                               zRotation: camera.zRotation)
                cameraDidChange = false
            }
        }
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
    /// The grid node is added as a child node of the camera, but reflects the bounds of the given map node.
    /// When `node` is `nil`, the grid represents the infinite background scrolling grid.
    func addGrid(for node: MapNode? = nil) {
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
    func grid(for node: MapNode) -> GridNode? {
        guard let camera else { return nil }

        return camera.children
            .compactMap { $0 as? GridNode }
            .filter { $0.node == node }
            .first
    }

    // MARK: - Editing

    func setTool(_ selection: ToolSelection) {
        guard selectedTool != selection else { return }
        print("🔨 \(selection)")

        tool?.cancel(in: self)

        tool = selection.tool()
        selectedTool = selection
    }

    // MARK: Maps

    @discardableResult
    func updateNode(for map: Map) -> MapNode {
        print("🗺️ \(map.name)")

        let nodeName = map.id
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: MapNode
        let cameraPosition: CGPoint?
        if let childNode = childNode(withName: nodeName) as? MapNode {
            node = childNode

            // Save the camera's position in the node coordinate space so we can adjust later.
            // SpriteKit BUG: `camera.contains(node)` always returns `false`.
            cameraPosition = if let camera, node.contains(camera.position) {
                convert(camera.position, to: node)
            } else {
                nil
            }
        } else {
            node = MapNode(for: map)
            node.name = nodeName

            addChild(node)
            addGrid(for: node)

            cameraPosition = nil
        }

        if !node.position.isAlmostEqual(to: map.position) {
            node.position = map.position
            print("position ← \(node.position)")
        }

        let oldScale = node.scale
        if !node.scale.isAlmostEqual(to: map.scale) {
            node.scale = map.scale
            print("scale ← \(node.scale)")
        }

        let oldAnchorPoint = node.anchorPoint
        if !node.anchorPoint.isAlmostEqual(to: map.anchorPoint) {
            node.anchorPoint = map.anchorPoint
            print("anchorPoint ← \(node.anchorPoint)")
        }

        if !node.zRotation.isAlmostEqual(to: map.zRotation) {
            node.zRotation = map.zRotation
            print("zRotation ← \(node.zRotation)")
        }

        // In order to give the illusion that we adjusted the grid, rather than the map, we scale and move the
        // camera too.
        if let cameraPosition,
           !node.scale.isAlmostEqual(to: oldScale) || !node.anchorPoint.isAlmostEqual(to: oldAnchorPoint)
        {
            // Scaling the camera by the ratio of change in the node scale gives the appearance it didn't change.
            setCamera(scaleBy: .square((node.scale / oldScale).max))

            // Moving the camera is trickier, we know where the camera's position was in node coordinate space, so
            // converting this back should center the camera on the same position as before. But we have to take
            // into account that changing the anchor point changes the zero point of the node's coordinate space.
            setCamera(position: convert(cameraPosition, from: node)
                + (oldAnchorPoint - node.anchorPoint) * convert(node.bounds.size, from: node))
        }

        return node
    }

    func node(forMap mapId: Map.ID) -> MapNode? {
        children
            .compactMap { $0 as? MapNode }
            .filter { $0.mapId == mapId }
            .first
    }

    /// Returns the map node at the point in this node’s coordinate system.
    /// - Parameter point: Point in this node’s coordinate system.
    /// - Returns: Map node at that point or `nil` if none was found.
    func mapNode(at point: CGPoint) -> MapNode? {
        nodes(at: point)
            .compactMap { $0 as? MapNode }
            .first
    }

    // MARK: Tokens

    @discardableResult
    func updateNode(for token: Token) -> TokenNode {
        print("🧌 \(token.creature!.name!)")

        let nodeName = token.id
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: TokenNode
        if let childNode = childNode(withName: nodeName) as? TokenNode {
            node = childNode
        } else {
            node = TokenNode(for: token)
            node.name = nodeName

            addChild(node)
        }

        if !node.size.isAlmostEqual(to: token.size) {
            node.size = token.size
            print("size ← \(node.size)")
        }

        if !node.position.isAlmostEqual(to: token.position) {
            node.position = token.position
            print("position ← \(node.position)")
        }

        return node
    }

    func node(forToken tokenId: Token.ID) -> TokenNode? {
        children
            .compactMap { $0 as? TokenNode }
            .filter { $0.tokenId == tokenId }
            .first
    }

    func tokenNode(at point: CGPoint) -> TokenNode? {
        nodes(at: point)
            .compactMap { $0 as? TokenNode }
            .first
    }
}
