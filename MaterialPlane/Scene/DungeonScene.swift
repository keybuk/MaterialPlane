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

    /// URL for the Dungeon document.
    ///
    /// Used against all SwiftUI advice to load video assets, because there's no other way to do it.
    var url: URL? {
        didSet {
            print("url ← \(url?.standardizedFileURL.path() ?? "—")")
        }
    }

    /// Size of a grid square when rendered to the display.
    var displaySize = CGSize.square(72) {
        didSet {
            // Only use a non-square grid if the screen is truly non-square.
            if displaySize.width.isAlmostEqual(to: displaySize.height, tolerance: 2) {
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
    var cameraNode: SKCameraNode {
        get {
            precondition(super.camera != nil, "DungeonScene is missing camera node")
            return super.camera!
        }
        set { super.camera = newValue }
    }

    /// Z positions assigned to nodes.
    enum ZPosition: CGFloat {
        case holoGrid
        case maps
        case mapGrids
        case tokens
        #if DEBUG
        case debug
        #endif
        case ui
    }

    init(dungeon: Dungeon, role: Dungeon.Role, url: URL? = nil, size: CGSize = .zero) {
        self.dungeon = dungeon
        self.role = role
        self.url = url

        super.init(size: size)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    // MARK: -

    // MARK: Lifecycle

    override func sceneDidLoad() {
        print("🪟 sceneDidLoad")
        #if DEBUG
        debugNode("SceneCenter", node: MarkerNode(.cyan))
        #endif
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
        for (key, map) in dungeon.maps {
            let mapNode = updateNode(forKey: key, default: MapNode(forKey: key, map: map)) { mapNode in
                addGridNode(for: mapNode)
            }
            if mapNode.update(from: map) {
                contentDidChange = true
            }

            let frame = mapNode.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame!)")
        }

        let removedMapNodes = mapNodes.filter { dungeon.maps[$0.key] == nil }
        if !removedMapNodes.isEmpty {
            removeChildren(in: removedMapNodes)
            contentDidChange = true

            for mapNode in removedMapNodes {
                if let gridNode = gridNode(for: mapNode) {
                    gridNode.removeFromParent()
                }
            }
        }

        var selectedFrame: CGRect?
        for (key, token) in dungeon.tokens {
            let tokenNode = updateNode(forKey: key, default: TokenNode(forKey: key, token: token))
            if tokenNode.update(from: token) {
                contentDidChange = true
            }

            let frame = tokenNode.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame!)")

            if dungeon.selection.contains(key) {
                selectedFrame = selectedFrame.map { $0.union(frame) } ?? frame
                print("selectedFrame ← \(selectedFrame!)")
            }
        }

        let removedTokenNodes = tokenNodes.filter { dungeon.tokens[$0.key] == nil }
        if !removedTokenNodes.isEmpty {
            removeChildren(in: removedTokenNodes)
            contentDidChange = true
        }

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
            updateSelectionNode()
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

        // Transform contentFrame and selectedFrame, applying the inverse of the camera rotation, to provide an
        // unrotated frame that fits the scene. Convert fittedArea into scene coordinates.
        let fittedContentFrame = contentFrame.rotated(by: -cameraNode.zRotation)
        let fittedSelectedFrame = selectedFrame.rotated(by: -cameraNode.zRotation)

        print("fittedContentFrame ← \(fittedContentFrame)")
        print("fittedSelectedFrame ← \(fittedSelectedFrame)")

        var cameraShouldChange = false
        let camera = dungeon.camera[role]

        let size = convert(fittedArea.size, from: cameraNode)
        if !camera.size.isAlmostEqual(to: size, tolerance: Camera.tolerance) {
            print("size ← \(size)")
            cameraShouldChange = true
        }

        let fittedPosition = fittedContentFrame.mid
        if !camera.fittedPosition.isAlmostEqual(to: fittedPosition, tolerance: Camera.tolerance) {
            print("fittedPosition ← \(fittedPosition)")
            cameraShouldChange = true
        }

        let fittedScale = fittedArea.size != .zero
            ? CGSize.square((fittedContentFrame.size / fittedArea.size).max)
            : .zero
        if !camera.fittedScale.isAlmostEqual(to: fittedScale, tolerance: Camera.tolerance) {
            print("fittedScale ← \(fittedScale)")
            cameraShouldChange = true
        }

        let selectedPosition = fittedSelectedFrame.mid
        if !camera.selectedPosition.isAlmostEqual(to: selectedPosition, tolerance: Camera.tolerance) {
            print("selectedPosition ← \(selectedPosition)")
            cameraShouldChange = true
        }

        let selectedScale = fittedArea.size != .zero
            ? CGSize.square((fittedSelectedFrame.size / fittedArea.size).max)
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
            self.dungeon.camera[self.role].size = size
            self.dungeon.camera[self.role].fittedPosition = fittedPosition
            self.dungeon.camera[self.role].fittedScale = fittedScale
            self.dungeon.camera[self.role].selectedPosition = selectedPosition
            self.dungeon.camera[self.role].selectedScale = selectedScale
            self.dungeon.camera[self.role].actualSizeScale = actualSizeScale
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
                self.dungeon.camera[self.role].position = self.cameraNode.position
                self.dungeon.camera[self.role].scale = self.cameraNode.scale
                self.dungeon.camera[self.role].rotation = self.cameraNode.zRotation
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
        } else if cameraChangeTime != nil {
            DispatchQueue.main.async {
                print("👷🏻‍♂️ cameraDidChange")
                self.dungeon.camera[self.role].position = self.cameraNode.position
                self.dungeon.camera[self.role].scale = self.cameraNode.scale
                self.dungeon.camera[self.role].rotation = self.cameraNode.zRotation
            }
            cameraChangeTime = nil
        }

        // Call the view's update function. It's not the delegate because then it would get called instead.
        (view as? DungeonSceneView)?.update(timeInterval)
    }

    // MARK: - Nodes

    /// Create a node if it doesn't exist.
    /// - Parameters:
    ///   - key: Key for the node.
    ///   - defaultValue: Value to use when creating the node.
    ///   - creation: Run if the node is newly created
    /// - Returns: Pre-existing or created node.
    func updateNode<Node: SKNode>(forKey key: Dungeon.Key,
                                  default defaultValue: @autoclosure () -> Node,
                                  creation: (Node) -> Void = { _ in })
        -> Node
    {
        let name = key
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        if let node = childNode(withName: name) as? Node {
            return node
        }

        let node = defaultValue()
        node.name = name
        addChild(node)
        creation(node)

        return node
    }

    /// Redraw camera nodes.
    ///
    /// Call after the camera position, scale, or rotation have been changed to ensure child nodes reflect the changes.
    func redrawNodes() {
        for case let node as RedrawableNode in cameraNode.children {
            node.draw()
        }
    }

    // MARK: Camera

    /// Adds the camera node to the scene.
    @discardableResult
    func addCameraNode() -> SKCameraNode {
        let cameraNode = SKCameraNode()

        // Set the initial camera position.
        cameraNode.position = dungeon.camera[role].position
        cameraNode.scale = dungeon.camera[role].scale
        cameraNode.zRotation = dungeon.camera[role].rotation

        addChild(cameraNode)
        self.cameraNode = cameraNode

        if role == .dungeonMaster {
            addGridNode()
        }

        #if DEBUG
        cameraNode.debugNode("CameraCenter", node: MarkerNode(.red))
        #endif

        return cameraNode
    }

    // MARK: Grids

    /// Adds a grid node overlaying the given node.
    /// - Parameter node: Node to overlay the grid onto.
    ///
    /// The grid node is added as a child node of the camera, but reflects the bounds of the given map node.
    /// When `node` is `nil`, the grid represents the infinite background scrolling grid.
    @discardableResult
    func addGridNode(for node: MapNode? = nil) -> GridNode? {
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
        cameraNode.children
            .map(GridNode.self)
            .filter { $0.node == node }
            .first
    }

    // MARK: Selection

    /// Selection node or `nil` if no selection.
    var selectionNode: SelectionNode? {
        cameraNode.children
            .first(SelectionNode.self)
    }

    /// Updates the selection node.
    /// - Returns: Selection node or `nil` if there is no selection.
    @discardableResult
    func updateSelectionNode() -> SelectionNode? {
        if dungeon.selection.isEmpty {
            selectionNode?.removeFromParent()
        } else if selectionNode == nil {
            let selectionNode = SelectionNode()
            cameraNode.addChild(selectionNode)
        }

        return selectionNode
    }

    // MARK: Maps

    /// Map nodes in the scene.
    var mapNodes: [MapNode] {
        children
            .map(MapNode.self)
    }

    /// Returns the map node for a given key.
    /// - Parameter key: Key of map.
    /// - Returns: Map node.
    func mapNode(forKey key: Dungeon.Key) -> MapNode? {
        mapNodes
            .filter { $0.key == key }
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

    /// Token nodes in the scene.
    var tokenNodes: [TokenNode] {
        children
            .map(TokenNode.self)
    }

    /// Returns the token node for a given key.
    /// - Parameter key: Key of token.
    /// - Returns: Token node.
    func tokenNode(forKey key: Dungeon.Key) -> TokenNode? {
        tokenNodes
            .filter { $0.key == key }
            .first
    }

    /// Returns the token node at the point in this node’s coordinate system.
    /// - Parameter point: Point in this node’s coordinate system.
    /// - Returns: Token node at that point or `nil` if none was found.
    func tokenNode(at point: CGPoint) -> TokenNode? {
        nodes(at: point)
            .first(TokenNode.self)
    }
}
