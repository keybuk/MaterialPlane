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

    let dungeon: Dungeon
    let role: Dungeon.Role

    /// URL for the Dungeon document.
    ///
    /// Used against all SwiftUI advice to load video assets, because there's no other way to do it.
    var url: URL? {
        didSet {
            print("url ← \(url?.standardizedFileURL.path(percentEncoded: false) ?? "—")")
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
        }
    }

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
        addCameraNode()
    }

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill

        // Update the size from the view, triggering didChangeSize()
        size = view.frame.size
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard size != oldSize else { return }
        print("size ← \(size)")
    }

    // MARK: Update Loop

    override func update(_ timeInterval: TimeInterval) {
        #if DEBUG
        debugNode("SceneCenter",
                  visible: dungeon.camera[role].debugOptions[.sceneCenter],
                  node: MarkerNode(.cyan))

        cameraNode.debugNode("CameraCenter",
                             visible: dungeon.camera[role].debugOptions[.cameraCenter],
                             node: MarkerNode(.red))
        #endif

        var contentFrame: CGRect?
        var selectedFrame: CGRect?

        // Update the scene nodes.
        _ = updateMaps(contentFrame: &contentFrame)
        let tokensDidChange = updateTokens(contentFrame: &contentFrame, selectedFrame: &selectedFrame)

        // Update the scene camera properties, and if they changed, the selection node.
        let framesDidChange = updateFrames(contentFrame: contentFrame, selectedFrame: selectedFrame)
        if framesDidChange || tokensDidChange {
            updateSelectionNode(selectedFrame: selectedFrame)
        }

        // Redraw camera-attached nodes.
        for node in cameraNode.childNodes(withType: RedrawableNode.self) {
            node.draw()
        }

        // Only update the dungeon camera once we have SpriteKit update without a camera change, otherwise we
        // overwhelm SwiftUI with updates.
        if cameraDidChange {
            if cameraChangeTime == nil {
                cameraChangeTime = timeInterval
            }
            cameraDidChange = false
        } else if cameraChangeTime != nil {
            Task {
                self.dungeon.camera.update(self.role) { camera in
                    camera.position = self.cameraNode.position
                    camera.scale = self.cameraNode.scale
                    camera.rotation = self.cameraNode.zRotation
                }
            }
            cameraChangeTime = nil
        }

        // Call the view's update function. It's not the delegate because then it would get called instead.
        (view as? DungeonSceneView)?.update(timeInterval)
    }

    /// Update MapNodes from the model Maps.
    /// - Parameter contentFrame: Accumulated content frame.
    /// - Returns: `true` if map nodes were changed.
    func updateMaps(contentFrame: inout CGRect?) -> Bool {
        var mapsDidChange = false
        for (key, map) in dungeon.maps {
            let mapNode = updateNode(withName: key.nodeName, default: MapNode(forKey: key, map: map)) { mapNode in
                addGridNode(for: mapNode)
            }
            mapsDidChange = mapNode.update(from: map) || mapsDidChange

            #if DEBUG
            cameraNode.debugNode("Project\(key.nodeName)",
                                 visible: dungeon.camera[role].debugOptions[.mapBounds],
                                 node: ProjectionNode(projecting: mapNode, color: .purple))
            #endif

            let frame = mapNode.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame
        }

        let removedMapNodes = childNodes(withType: MapNode.self)
            .filter { dungeon.maps[$0.key] == nil }
        if !removedMapNodes.isEmpty {
            removeChildren(in: removedMapNodes)
            mapsDidChange = true

            for mapNode in removedMapNodes {
                if let gridNode = gridNode(for: mapNode) {
                    gridNode.removeFromParent()
                }
            }
        }

        return mapsDidChange
    }

    /// Update TokenNodes from the model Tokens.
    /// - Parameters:
    ///   - contentFrame: Accumulated content frame.
    ///   - selectedFrame: Accumulated selected frame.
    /// - Returns: `true` if token nodes were changed.
    func updateTokens(contentFrame: inout CGRect?, selectedFrame: inout CGRect?) -> Bool {
        var tokensDidChange = false
        for (key, token) in dungeon.tokens {
            let tokenNode = updateNode(withName: key.nodeName, default: TokenNode(forKey: key, token: token))
            tokensDidChange = tokenNode.update(from: token) || tokensDidChange

            #if DEBUG
            cameraNode.debugNode("Project\(key.nodeName)",
                                 visible: dungeon.camera[role].debugOptions[.tokenBounds],
                                 node: ProjectionNode(projecting: tokenNode, color: .brown))
            #endif

            let frame = tokenNode.calculateAccumulatedFrame()
            contentFrame = contentFrame.map { $0.union(frame) } ?? frame

            if dungeon.selection.contains(key) {
                selectedFrame = selectedFrame.map { $0.union(frame) } ?? frame
            }
        }

        let removedTokenNodes = childNodes(withType: TokenNode.self)
            .filter { dungeon.tokens[$0.key] == nil }
        if !removedTokenNodes.isEmpty {
            removeChildren(in: removedTokenNodes)
            tokensDidChange = true
        }

        return tokensDidChange
    }

    /// Update scene camera properties.
    /// - Parameters:
    ///   - contentFrame: Accumulated content frame.
    ///   - selectedFrame: Accumulated selected frame.
    /// - Returns: `true` if scene camera properites were changed.
    func updateFrames(contentFrame: CGRect?, selectedFrame: CGRect?) -> Bool {
        var framesDidChange = false

        // Ideally we'd use the safe area for fitting content, with the camera center in the center of the safe area,
        // rather than the view. Unfortunately it doesn't seem that there's any way to get SpriteKit to do that, the
        // camera is fixed at the view center.
        let safeAreaInsets = view?.safeAreaInsets ?? .zero
        let fittedArea = CGRect(origin: .zero, size: size).insetBy(safeAreaInsets.centered)

        let camera = dungeon.camera[role]

        // Convert fittedArea into scene coordinates to give the visible portion of the scene.
        let size = convert(fittedArea.size, from: cameraNode)
        if !camera.size.isAlmostEqual(to: size, tolerance: Camera.tolerance) {
            print("size ← \(size)")
            framesDidChange = true
        }

        // Transform contentFrame, applying the inverse of the camera rotation, to provide a frame that fits the
        // rotated scene.
        let contentFrame = (contentFrame ?? .zero).rotated(by: -cameraNode.zRotation)
        let fittedPosition = contentFrame.mid
        if !camera.fittedPosition.isAlmostEqual(to: fittedPosition, tolerance: Camera.tolerance) {
            print("fittedPosition ← \(fittedPosition)")
            framesDidChange = true
        }

        let fittedScale: CGSize = fittedArea.size != .zero
            ? .square((contentFrame.size / fittedArea.size).max)
            : .zero
        if !camera.fittedScale.isAlmostEqual(to: fittedScale, tolerance: Camera.tolerance) {
            print("fittedScale ← \(fittedScale)")
            framesDidChange = true
        }

        // Transform selectedFrame, applying the inverse of the camera rotation, to provide a frame that fits the
        // rotated selection.
        let selectedFrame = (selectedFrame ?? .zero).rotated(by: -cameraNode.zRotation)
        let selectedPosition = selectedFrame.mid
        if !camera.selectedPosition.isAlmostEqual(to: selectedPosition, tolerance: Camera.tolerance) {
            print("selectedPosition ← \(selectedPosition)")
            framesDidChange = true
        }

        let selectedScale: CGSize = fittedArea.size != .zero
            ? .square((selectedFrame.size / fittedArea.size).max)
            : .zero
        if !camera.selectedScale.isAlmostEqual(to: selectedScale, tolerance: Camera.tolerance) {
            print("selectedScale ← \(selectedScale)")
            framesDidChange = true
        }

        let actualSizeScale = dungeon.gridSize / displaySize
        if !camera.actualSizeScale.isAlmostEqual(to: actualSizeScale, tolerance: Camera.tolerance) {
            print("actualSizeScale ← \(actualSizeScale)")
            framesDidChange = true

            // Update camera scale to new 1:1 scale if at previous 1:1 scale.
            if camera.scale.isAlmostEqual(to: camera.actualSizeScale, tolerance: Camera.tolerance) {
                setCamera(scale: actualSizeScale)
            }
        }

        if framesDidChange {
            Task {
                self.dungeon.camera.update(self.role) { camera in
                    camera.size = size
                    camera.fittedPosition = fittedPosition
                    camera.fittedScale = fittedScale
                    camera.selectedPosition = selectedPosition
                    camera.selectedScale = selectedScale
                    camera.actualSizeScale = actualSizeScale
                }
            }
        }

        return framesDidChange
    }

    // MARK: -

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

        return cameraNode
    }

    /// Set SpriteKit camera parameters.
    /// - Parameters:
    ///   - position: New position for the camera, or `nil` to leave unchanged.
    ///   - vector: Vector to move the camera position by, or `nil` to leave unchanged.
    ///   - scale: New scale for the camera, or `nil` to leave unchanged.
    ///   - factor: Factor to scale the camera by, or `nil` to leave unchanged.
    ///   - zRotation: New rotation for the camera, or `nil` to leave unchanged.
    ///   - angle: Angle to rotate the camera by, or `nil` to leave unchanged.
    ///
    /// Parameters are applied in argument order.
    func setCamera(position: CGPoint? = nil,
                   moveBy vector: CGSize? = nil,
                   scale: CGSize? = nil,
                   scaleBy factor: CGSize? = nil,
                   zRotation: CGFloat? = nil,
                   rotateBy angle: CGFloat? = nil)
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
    }

    // MARK: Grids

    /// Adds a grid node overlaying the given node.
    /// - Parameter mapNode: Node to overlay the grid onto.
    ///
    /// The grid node is added as a child node of the camera, but reflects the bounds of the given map node.
    /// When `node` is `nil`, the grid represents the infinite background scrolling grid.
    @discardableResult
    func addGridNode(for mapNode: MapNode? = nil) -> GridNode? {
        let gridNode = GridNode(mapNode: mapNode)
        if mapNode != nil {
            gridNode.strokeColor = GridNode.overlayColor
            gridNode.zPosition = ZPosition.mapGrids.rawValue
        } else {
            gridNode.strokeColor = GridNode.holodeckColor
            gridNode.zPosition = ZPosition.holoGrid.rawValue
        }
        cameraNode.addChild(gridNode)

        return gridNode
    }

    /// Returns the grid node overlaying the given node,
    /// - Parameter mapNode: Node the grid node is overlaying.
    /// - Returns: Grid node that overlays the given node, or `nil` if none exists.
    func gridNode(for mapNode: MapNode? = nil) -> GridNode? {
        cameraNode
            .childNodes(withType: GridNode.self)
            .filter { $0.mapNode == mapNode }
            .first
    }

    // MARK: Selection

    /// Updates SelectionNode.
    /// - Returns: Selection node or `nil` if there is no selection.
    @discardableResult
    func updateSelectionNode(selectedFrame: CGRect?) -> SelectionNode? {
        guard role == .dungeonMaster else { return nil }

        var selectionNode = cameraNode.childNode(withType: SelectionNode.self)
        if dungeon.selection.isEmpty {
            selectionNode?.removeFromParent()
            selectionNode = nil
        } else if selectionNode == nil {
            selectionNode = SelectionNode()
            cameraNode.addChild(selectionNode!)
        }

        selectionNode?.rect = selectedFrame ?? .zero

        return selectionNode
    }
}
