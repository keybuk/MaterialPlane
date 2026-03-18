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
    let role: Dungeon.Role

    /// Size of a grid square when rendered to the display.
    var displaySize = CGSize.square(72) {
        didSet {
            // Only use a non-square grid if the screen is truly non-square.
            if displaySize.width.isAlmostEqual(to: displaySize.height, tolerance: 2.0) {
                displaySize = displaySize.constrainedToSquare
            }
            print("displaySize ← \(displaySize)")

            didUpdateScene()
        }
    }

    /// Safe area insets received from SwiftUI.
    var safeAreaInsets = NSDirectionalEdgeInsetsZero

    /// Safe area in camera coordinates.
    var safeArea = CGRect.zero

    /// Area within we fit the scene in camera coordinates.
    var fittedArea = CGRect.zero

    /// Calculated frame containing the contents of the scene.
    var contentFrame = CGRect.zero

    /// Calculated frame containing the contents of the selection.
    var selectedFrame = CGRect.zero

    /// Whether a camera change has occurred.
    private var cameraDidChange = false

    /// Time interval last camera change occurred.
    private var cameraChangeTime: TimeInterval?

    /// The camera node in the scene that determines what part of the scene’s coordinate space is visible in the view.
    weak var cameraNode: SKCameraNode? {
        get { super.camera }
        set { super.camera = newValue }
    }

    /// Rect of view currently visible within the camera.
    var visibleRect: CGRect {
        if let cameraNode {
            CGRect(bounds: convert(fittedArea.size, from: cameraNode),
                   origin: cameraNode.position)
                .rotated(by: cameraNode.zRotation)
        } else {
            .zero
        }
    }

    /// Z positions assigned to nodes.
    enum ZPosition: CGFloat {
        case holoGrid
        case maps
        case mapGrids
        case tokens
        case ui
    }

    init(dungeon: Dungeon, role: Dungeon.Role, size: CGSize = .zero) {
        self.dungeon = dungeon
        self.role = role

        super.init(size: size)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: -

    // MARK: Lifecycle

    override func sceneDidLoad() {
        print("🪟 sceneDidLoad")
        addCameraNode()
    }

    override func didMove(to view: SKView) {
        print("🪟 didMove(to:)")
        scaleMode = .resizeFill

        // Update the size from the view, triggering didChangeSize()
        size = view.frame.size
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard size != oldSize else { return }
        print("🪟 didChangeSize")
        print("size ← \(size)")

        didUpdateScene()
        redrawNodes()
    }

    // MARK: Updates

    /// Update the SpriteKit scene from the model.
    func updateScene() {
        print("👨🏼‍💻 updateScene")

        var contentDidChange = false
        var contentFrame: CGRect?
        for map in dungeon.maps.values {
            let node = updateNode(for: map, &contentDidChange)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame!)")
        }

        let removedMapNodes = children
            .map(MapNode.self)
            .filter { dungeon.maps[$0.mapId] == nil }
        removeChildren(in: removedMapNodes)
        if !removedMapNodes.isEmpty { contentDidChange = true }

        for mapNode in removedMapNodes {
            if let gridNode = gridNode(for: mapNode) {
                gridNode.removeFromParent()
            }
        }

        var selectedFrame: CGRect?
        for token in dungeon.tokens.values {
            let node = updateNode(for: token, &contentDidChange)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame!)")

            if dungeon.selectedTokens.contains(token.id) {
                selectedFrame = selectedFrame.map { $0.union(frame) } ?? frame
                print("selectedFrame ← \(selectedFrame!)")
            }
        }

        let removedTokenNodes = children
            .map(TokenNode.self)
            .filter { dungeon.tokens[$0.tokenId] == nil }
        removeChildren(in: removedTokenNodes)
        if !removedTokenNodes.isEmpty { contentDidChange = true }

        // Update content frames.
        contentFrame = contentFrame ?? .zero
        if self.contentFrame != contentFrame! {
            self.contentFrame = contentFrame!
            contentDidChange = true
        }

        selectedFrame = selectedFrame ?? .zero
        if self.selectedFrame != selectedFrame! {
            self.selectedFrame = selectedFrame!
            contentDidChange = true
        }

        guard contentDidChange else { return }

        if role == .dungeonMaster {
            if self.selectedFrame.isEmpty {
                removeSelectionNode()
            } else {
                addSelectionNode()
            }
        }

        didUpdateScene()
        redrawNodes()
    }

    /// Called when the SpriteKit scene changes.
    ///
    /// Updates the ``safeArea`` and ``fittedArea`` properties, and the camera model.
    private func didUpdateScene() {
        print("🪟 didUpdateScene")

        // Ideally we'd use the safe area for fitting content, with the camera center in the center of the safe area,
        // rather than the view. Unfortunately it doesn't seem that there's any way to get SpriteKit to do that, the
        // camera is fixed at the view center.
        safeArea = CGRect(origin: .zero, size: size).insetBy(safeAreaInsets)
        fittedArea = CGRect(origin: .zero, size: size).insetBy(safeAreaInsets.centered)

        print("safeArea ← \(safeArea)")
        print("fittedArea ← \(fittedArea)")

        guard let camera = dungeon.camera[role] else { return }

        // Transform contentFrame and selectedFrame, applying the inverse of the camera rotation, to provide an
        // unrotated frame that fits the scene.
        let (contentFrame, selectedFrame) = if let cameraNode {
            (contentFrame.rotated(by: -cameraNode.zRotation), selectedFrame.rotated(by: -cameraNode.zRotation))
        } else {
            (contentFrame, selectedFrame)
        }

        print("contentFrame [rotated] ← \(contentFrame)")
        print("selectedFrame [rotated] ← \(selectedFrame)")

        var cameraShouldChange = false

        let fittedPosition = contentFrame.mid
        if !camera.fittedPosition.isAlmostEqual(to: fittedPosition, tolerance: Camera.tolerance) {
            print("fittedPosition ← \(fittedPosition)")
            cameraShouldChange = true
        }

        let fittedScale = fittedArea.size != .zero
            ? CGSize.square((contentFrame.size / fittedArea.size).max)
            : .zero
        if !camera.fittedScale.isAlmostEqual(to: fittedScale, tolerance: Camera.tolerance) {
            print("fittedScale ← \(fittedScale)")
            cameraShouldChange = true
        }

        let selectedPosition = selectedFrame.mid
        if !camera.selectedPosition.isAlmostEqual(to: selectedPosition, tolerance: Camera.tolerance) {
            print("selectedPosition ← \(selectedPosition)")
            cameraShouldChange = true
        }

        let selectedScale = fittedArea.size != .zero
            ? CGSize.square((selectedFrame.size / fittedArea.size).max)
            : .zero
        if !camera.selectedScale.isAlmostEqual(to: selectedScale, tolerance: Camera.tolerance) {
            print("selectedScale ← \(selectedScale)")
            cameraShouldChange = true
        }

        let actualSizeScale = dungeon.gridSize / displaySize
        if !camera.actualSizeScale.isAlmostEqual(to: actualSizeScale, tolerance: Camera.tolerance) {
            print("actualSizeScale ← \(actualSizeScale)")
            cameraShouldChange = true

            // Update camera scale to new 1:1 scale if at previous 1:1 scale.
            if camera.scale.isAlmostEqual(to: camera.actualSizeScale, tolerance: Camera.tolerance) {
                setCamera(scale: actualSizeScale)
            }
        }

        guard cameraShouldChange else { return }
        DispatchQueue.main.async {
            print("👷🏻‍♂️ didUpdateScene")
            self.dungeon.camera.modifyValue(forKey: self.role) { camera in
                camera.fittedPosition = fittedPosition
                camera.fittedScale = fittedScale
                camera.selectedPosition = selectedPosition
                camera.selectedScale = selectedScale
                camera.actualSizeScale = actualSizeScale
            }
        }
    }

    /// Set SpriteKit camera parameters.
    /// - Parameters:
    ///   - position: New position for the camera, or `nil` to leave unchanged.
    ///   - vector: Vector to move the camera position by, or `nil` to leave unchanged.
    ///   - scale: New scale for the camera, or `nil` to leave unchanged.
    ///   - factor: Factor to scale the camera by, or `nil` to leave unchanged.
    ///   - zRotation: New rotation for the camera, or `nil` to leave unchanged.
    ///   - angle: Angle to rotate the camera by, or `nil` to leave unchanged.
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
        guard let cameraNode else { return }

        if let position,
           !cameraNode.position.isAlmostEqual(to: position, tolerance: Camera.tolerance)
        {
            cameraNode.position = position
            print("🎥 ← \(cameraNode.position)")
            cameraDidChange = true
        }

        if let vector,
           !cameraNode.position.isAlmostEqual(to: cameraNode.position + vector, tolerance: Camera.tolerance)
        {
            cameraNode.position += vector
            print("🎥 ← \(cameraNode.position) = \(cameraNode.position - vector) + \(vector)")
            cameraDidChange = true
        }

        if let scale,
           scale.min > 0,
           !cameraNode.scale.isAlmostEqual(to: scale, tolerance: Camera.tolerance)
        {
            cameraNode.scale = scale
            print("📏 ← \(cameraNode.scale)")
            cameraDidChange = true
        }

        if let factor,
           factor.min > 0,
           !cameraNode.scale.isAlmostEqual(to: cameraNode.scale * factor, tolerance: Camera.tolerance)
        {
            cameraNode.scale *= factor
            print("📏 ← \(cameraNode.scale) = \(cameraNode.scale / factor) * \(factor)")
            cameraDidChange = true
        }

        if let zRotation,
           !cameraNode.zRotation.isAlmostEqual(to: zRotation, tolerance: Camera.tolerance)
        {
            cameraNode.zRotation = zRotation
            print("📐 ← \(cameraNode.zRotation)")
            cameraDidChange = true
        }

        if let angle,
           !cameraNode.zRotation.isAlmostEqual(to: cameraNode.zRotation + angle, tolerance: Camera.tolerance)
        {
            cameraNode.zRotation += angle
            print("📐 ← \(cameraNode.zRotation) = \(cameraNode.zRotation - angle) + \(angle)")
            cameraDidChange = true
        }

        guard cameraDidChange else { return }
        if !coalesceUpdates {
            DispatchQueue.main.async {
                print("👷🏻‍♂️ setCamera")
                self.dungeon.camera.modifyValue(forKey: self.role) { camera in
                    camera.position = cameraNode.position
                    camera.scale = cameraNode.scale
                    camera.rotation = cameraNode.zRotation
                }
            }
            cameraDidChange = false
        }

        redrawNodes()
    }

    override func update(_ timeInterval: TimeInterval) {
        // Only update the dungeon camera once we have SpriteKit update without a camera change, otherwise we
        // overwhelm SwiftUI with updates.
        if cameraDidChange {
            if cameraChangeTime == nil {
                cameraChangeTime = timeInterval
            }
            cameraDidChange = false
        } else if cameraChangeTime != nil, let cameraNode {
            DispatchQueue.main.async {
                print("👷🏻‍♂️ cameraDidChange")
                self.dungeon.camera.modifyValue(forKey: self.role) { camera in
                    camera.position = cameraNode.position
                    camera.scale = cameraNode.scale
                    camera.rotation = cameraNode.zRotation
                }
            }
            cameraChangeTime = nil
        }

        // Call the view's update function. It's not the delegate because then it would get called instead.
        (view as? DungeonSceneView)?.update(timeInterval)
    }

    // MARK: -

    // MARK: Camera Node

    /// Adds the camera node to the scene.
    @discardableResult
    func addCameraNode() -> SKCameraNode {
        let cameraNode = SKCameraNode()

        // Set the initial camera position.
        if let camera = dungeon.camera[role] {
            cameraNode.position = camera.position
            cameraNode.scale = camera.scale
            cameraNode.zRotation = camera.rotation
        }

        addChild(cameraNode)
        self.cameraNode = cameraNode

        if role == .dungeonMaster {
            addGridNode()
        }

        return cameraNode
    }

    /// Redraw camera nodes.
    ///
    /// Call after the camera position, scale, or rotation have been changed to ensure child nodes reflect the changes.
    func redrawNodes() {
        guard let cameraNode else { return }

        for case let node as RedrawableNode in cameraNode.children {
            node.draw()
        }
    }

    // MARK: Grid Nodes

    /// Adds a grid node overlaying the given node.
    /// - Parameter node: Node to overlay the grid onto.
    ///
    /// The grid node is added as a child node of the camera, but reflects the bounds of the given map node.
    /// When `node` is `nil`, the grid represents the infinite background scrolling grid.
    @discardableResult
    func addGridNode(for node: MapNode? = nil) -> GridNode? {
        guard let cameraNode else { return nil }

        let gridNode = GridNode(overlaying: node)
        if node != nil {
            gridNode.strokeColor = GridNode.overlayColor
            gridNode.zPosition = ZPosition.mapGrids.rawValue
        } else {
            gridNode.strokeColor = GridNode.holodeckColor
            gridNode.zPosition = ZPosition.holoGrid.rawValue
        }
        cameraNode.addChild(gridNode)

        gridNode.draw()

        return gridNode
    }

    /// Returns the grid node overlaying the given node,
    /// - Parameter node: Node the grid node is overlaying.
    /// - Returns: Grid node that overlays the given node, or `nil` if none exists.
    func gridNode(for node: MapNode? = nil) -> GridNode? {
        guard let cameraNode else { return nil }

        return cameraNode.children
            .map(GridNode.self)
            .filter { $0.node == node }
            .first
    }

    // MARK: Selection Node

    var selectionNode: SelectionNode? {
        cameraNode?.children
            .first(SelectionNode.self)
    }

    @discardableResult
    func addSelectionNode() -> SelectionNode? {
        guard let cameraNode else { return nil }
        guard selectionNode == nil else { return selectionNode }

        let node = SelectionNode()
        cameraNode.addChild(node)

        return node
    }

    func removeSelectionNode() {
        guard let selectionNode else { return }

        selectionNode.removeFromParent()
    }

    // MARK: Map Nodes

    @discardableResult
    func updateNode(for map: Map, _ contentDidChange: inout Bool) -> MapNode {
        print("🗺️ \(map.name)")

        let nodeName = map.id
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: MapNode
        let cameraPosition: CGPoint?
        if let childNode = childNode(withName: nodeName) as? MapNode {
            node = childNode

            // Save the camera's position in node coordinates so we can adjust later.
            // SpriteKit BUG: `camera.contains(node)` always returns `false`.
            cameraPosition = if let cameraNode, node.contains(cameraNode.position) {
                convert(cameraNode.position, to: node)
            } else {
                nil
            }
        } else {
            node = MapNode(for: map)
            node.name = nodeName

            addChild(node)
            addGridNode(for: node)

            cameraPosition = nil
            contentDidChange = true
        }

        if !node.position.isAlmostEqual(to: map.position) {
            node.position = map.position
            print("position ← \(node.position)")
            contentDidChange = true
        }

        let oldScale = node.scale
        if !node.scale.isAlmostEqual(to: map.scale) {
            node.scale = map.scale
            print("scale ← \(node.scale)")
            contentDidChange = true
        }

        let oldAnchorPoint = node.anchorPoint
        if !node.anchorPoint.isAlmostEqual(to: map.anchorPoint) {
            node.anchorPoint = map.anchorPoint
            print("anchorPoint ← \(node.anchorPoint)")
            contentDidChange = true
        }

        if !node.zRotation.isAlmostEqual(to: map.zRotation) {
            node.zRotation = map.zRotation
            print("zRotation ← \(node.zRotation)")
            contentDidChange = true
        }

        // In order to give the illusion that we adjusted the grid, rather than the map, we scale and move the
        // camera too.
        if let cameraPosition,
           !node.scale.isAlmostEqual(to: oldScale) || !node.anchorPoint.isAlmostEqual(to: oldAnchorPoint)
        {
            // Scaling the camera by the ratio of change in the node scale gives the appearance it didn't change.
            setCamera(scaleBy: .square((node.scale / oldScale).max))

            // Moving the camera is trickier, we know where the camera's position was in node coordinates, so
            // converting this back should center the camera on the same position as before. But we have to take
            // into account that changing the anchor point changes the zero point of the node's coordinate system.
            setCamera(position: convert(cameraPosition, from: node)
                + (oldAnchorPoint - node.anchorPoint) * convert(node.bounds.size, from: node))
        }

        return node
    }

    func node(forMap mapId: Map.ID) -> MapNode? {
        children
            .map(MapNode.self)
            .filter { $0.mapId == mapId }
            .first
    }

    /// Returns the map node at the point in this node’s coordinate system.
    /// - Parameter point: Point in this node’s coordinate system.
    /// - Returns: Map node at that point or `nil` if none was found.
    func mapNode(at point: CGPoint) -> MapNode? {
        nodes(at: point)
            .first(MapNode.self)
    }

    // MARK: Token Nodes

    @discardableResult
    func updateNode(for token: Token, _ contentDidChange: inout Bool) -> TokenNode {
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
            contentDidChange = true
        }

        if !node.size.isAlmostEqual(to: token.size) {
            node.size = token.size
            print("size ← \(node.size)")
            contentDidChange = true
        }

        if !node.position.isAlmostEqual(to: token.position) {
            node.position = token.position
            print("position ← \(node.position)")
            contentDidChange = true
        }

        return node
    }

    var tokenNodes: [TokenNode] {
        children
            .map(TokenNode.self)
    }

    func node(forToken tokenId: Token.ID) -> TokenNode? {
        tokenNodes
            .filter { $0.tokenId == tokenId }
            .first
    }

    func tokenNode(at point: CGPoint) -> TokenNode? {
        nodes(at: point)
            .first(TokenNode.self)
    }
}
