//
//  DungeonScene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import Carbon.HIToolbox.Events
import FifthEdition
import OrderedCollections
import OSLog
import SpriteKit

/// Scene rendering a dungeon for the Dungeon Master or the players.
final class DungeonScene: SKScene {
    /// Dungeon rendered by the scene.
    let dungeon: Dungeon

    /// Role the scene is rendered for.
    let role: Dungeon.Role

    /// Size of a grid square when rendered to the display.
    var displaySize = CGSize.square(72) {
        didSet {
            // Only use a non-square grid if the screen is truly non-square.
            if displaySize.width.isAlmostEqual(to: displaySize.height, tolerance: 2) {
                displaySize = displaySize.constrainedToSquare
            }
            Logger.scene.debug("displaySize ← \(String(describing: self.displaySize), privacy: .public)")
        }
    }

    /// The camera node in the scene that determines what part of the scene’s coordinate space is visible in the view.
    var cameraNode: CameraNode {
        get {
            precondition(super.camera != nil, "DungeonScene is missing camera node")
            return super.camera as! CameraNode
        }
        set { super.camera = newValue }
    }

    /// Whether a camera change has occurred.
    private var cameraDidChange = false

    /// Create a scene.
    /// - Parameters:
    ///   - dungeon: Dungeon to render.
    ///   - role: Role to render the dungeon for.
    ///   - size: Size of the scene.
    init(dungeon: Dungeon, role: Dungeon.Role, size: CGSize = .zero) {
        self.dungeon = dungeon
        self.role = role

        super.init(size: size)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    // MARK: -

    // MARK: Lifecycle

    override func sceneDidLoad() {
        backgroundColor = .sceneBackground
        addCameraNode()
    }

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill

        // Update the size from the view, triggering didChangeSize().
        size = view.frame.size
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard size != oldSize else { return }
        Logger.scene.debug("size ← \(String(describing: self.size), privacy: .public)")
    }

    // MARK: Update Loop

    /// Time interval last camera change occurred.
    private var cameraChangeTime: TimeInterval?

    override func update(_ timeInterval: TimeInterval) {
        #if DEBUG
        debugNode("SceneCenter",
                  visible: dungeon.cameras[role].debugOptions[.sceneCenter],
                  node: MarkerNode(.cyan))

        cameraNode.debugNode("CameraCenter",
                             visible: dungeon.cameras[role].debugOptions[.cameraCenter],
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
        for case let node as any RedrawableNode in cameraNode.children {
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
                self.dungeon.cameras.update(self.role) { camera in
                    camera.position = self.cameraNode.position
                    camera.scale = self.cameraNode.scale
                    camera.rotation = self.cameraNode.zRotation
                }
            }
            cameraChangeTime = nil
        }

        cameraNode.update(timeInterval)
    }

    /// Update MapNodes from the model Maps.
    /// - Parameter contentFrame: Accumulated content frame.
    /// - Returns: `true` if map nodes were changed.
    func updateMaps(contentFrame: inout CGRect?) -> Bool {
        var mapsDidChange = false
        for (key, map) in dungeon.maps {
            let mapNode = updateNode(
                withName: key.nodeName,
                default: MapNode(forKey: key, url: dungeon.resolve(map.asset)?.url),
            ) { mapNode in
                let gridNode = GridNode(mapNode: mapNode)
                cameraNode.addChild(gridNode)
            }
            mapsDidChange = mapNode.update(from: map) || mapsDidChange

            #if DEBUG
            cameraNode.debugNode("Project\(key.nodeName)",
                                 visible: dungeon.cameras[role].debugOptions[.mapBounds],
                                 node: ProjectionNode(projecting: mapNode, color: .purple))
            #endif

            let frame = mapNode.calculateAccumulatedFrame()
            contentFrame = if let contentFrame { contentFrame.union(frame) } else { frame }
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
            let tokenNode = updateNode(
                withName: key.nodeName,
                default: TokenNode(forKey: key, url: dungeon.resolve(token.asset)?.url, size: token.size),
            )
            tokensDidChange = tokenNode.update(from: token) || tokensDidChange

            #if DEBUG
            cameraNode.debugNode("Project\(key.nodeName)",
                                 visible: dungeon.cameras[role].debugOptions[.tokenBounds],
                                 node: ProjectionNode(projecting: tokenNode, color: .brown))
            #endif

            let frame = tokenNode.calculateAccumulatedFrame()
            contentFrame = if let contentFrame { contentFrame.union(frame) } else { frame }

            if dungeon.selection.contains(key) {
                selectedFrame = if let selectedFrame { selectedFrame.union(frame) } else { frame }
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

        let camera = dungeon.cameras[role]

        // Convert fittedArea into scene coordinates to give the visible portion of the scene.
        let size = convert(fittedArea.size, from: cameraNode)
        if !camera.size.isAlmostEqual(to: size, tolerance: Camera.tolerance) {
            Logger.scene.debug("size ← \(String(describing: size), privacy: .public)")
            framesDidChange = true
        }

        // Transform contentFrame, applying the inverse of the camera rotation, to provide a frame that fits the
        // rotated scene.
        let contentFrame = (contentFrame ?? .zero).rotated(by: -cameraNode.zRotation)
        let fittedPosition = contentFrame.mid
        if !camera.fittedPosition.isAlmostEqual(to: fittedPosition, tolerance: Camera.tolerance) {
            Logger.scene.debug("fittedPosition ← \(String(describing: fittedPosition), privacy: .public)")
            framesDidChange = true
        }

        let fittedScale: CGSize = fittedArea.size != .zero
            ? .square((contentFrame.size / fittedArea.size).max)
            : .zero
        if !camera.fittedScale.isAlmostEqual(to: fittedScale, tolerance: Camera.tolerance) {
            Logger.scene.debug("fittedScale ← \(String(describing: fittedScale), privacy: .public)")
            framesDidChange = true
        }

        // Transform selectedFrame, applying the inverse of the camera rotation, to provide a frame that fits the
        // rotated selection.
        let selectedFrame = (selectedFrame ?? .zero).rotated(by: -cameraNode.zRotation)
        let selectedPosition = selectedFrame.mid
        if !camera.selectedPosition.isAlmostEqual(to: selectedPosition, tolerance: Camera.tolerance) {
            Logger.scene.debug("selectedPosition ← \(String(describing: selectedPosition), privacy: .public)")
            framesDidChange = true
        }

        let selectedScale: CGSize = fittedArea.size != .zero
            ? .square((selectedFrame.size / fittedArea.size).max)
            : .zero
        if !camera.selectedScale.isAlmostEqual(to: selectedScale, tolerance: Camera.tolerance) {
            Logger.scene.debug("selectedScale ← \(String(describing: selectedScale), privacy: .public)")
            framesDidChange = true
        }

        let actualSizeScale = dungeon.gridSize / displaySize
        if !camera.actualSizeScale.isAlmostEqual(to: actualSizeScale, tolerance: Camera.tolerance) {
            Logger.scene.debug("actualSizeScale ← \(String(describing: actualSizeScale), privacy: .public)")
            framesDidChange = true

            // Update camera scale to new 1:1 scale if at previous 1:1 scale.
            if camera.scale.isAlmostEqual(to: camera.actualSizeScale, tolerance: Camera.tolerance) {
                setCamera(scale: actualSizeScale)
            }
        }

        if framesDidChange {
            Task {
                self.dungeon.cameras.update(self.role) { camera in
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
    func addCameraNode() -> CameraNode {
        let cameraNode = CameraNode()

        // Set the initial camera position.
        cameraNode.position = dungeon.cameras[role].position
        cameraNode.scale = dungeon.cameras[role].scale
        cameraNode.zRotation = dungeon.cameras[role].rotation

        addChild(cameraNode)
        self.cameraNode = cameraNode

        if role == .dungeonMaster {
            let gridNode = GridNode()
            cameraNode.addChild(gridNode)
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
            Logger.scene.debug("🎥 ← \(String(describing: self.cameraNode.position), privacy: .public)")
            cameraDidChange = true
        }

        if let vector,
           !cameraNode.position.isAlmostEqual(to: cameraNode.position + vector, tolerance: Camera.tolerance)
        {
            cameraNode.position += vector
            Logger.scene.debug(
                "🎥 ← \(String(describing: self.cameraNode.position), privacy: .public) = \(String(describing: self.cameraNode.position - vector), privacy: .public) + \(String(describing: vector), privacy: .public)",
            )
            cameraDidChange = true
        }

        if let scale,
           scale.min > 0,
           !cameraNode.scale.isAlmostEqual(to: scale, tolerance: Camera.tolerance)
        {
            cameraNode.scale = scale
            Logger.scene.debug("📏 ← \(String(describing: self.cameraNode.scale), privacy: .public)")
            cameraDidChange = true
        }

        if let factor,
           factor.min > 0,
           !cameraNode.scale.isAlmostEqual(to: cameraNode.scale * factor, tolerance: Camera.tolerance)
        {
            cameraNode.scale *= factor
            Logger.scene.debug(
                "📏 ← \(String(describing: self.cameraNode.scale), privacy: .public) = \(String(describing: self.cameraNode.scale / factor), privacy: .public) * \(String(describing: factor), privacy: .public)",
            )
            cameraDidChange = true
        }

        if let zRotation,
           !cameraNode.zRotation.isAlmostEqual(to: zRotation, tolerance: Camera.tolerance)
        {
            cameraNode.zRotation = zRotation
            Logger.scene.debug("📐 ← \(self.cameraNode.zRotation, privacy: .public)")
            cameraDidChange = true
        }

        if let angle,
           !cameraNode.zRotation.isAlmostEqual(to: cameraNode.zRotation + angle, tolerance: Camera.tolerance)
        {
            cameraNode.zRotation += angle
            Logger.scene.debug(
                "📐 ← \(self.cameraNode.zRotation, privacy: .public) = \(self.cameraNode.zRotation - angle, privacy: .public) + \(angle, privacy: .public)",
            )
            cameraDidChange = true
        }
    }

    // MARK: Grids

    /// Returns the grid node overlaying the given node,
    /// - Parameter mapNode: Node the grid node is overlaying.
    /// - Returns: Grid node that overlays the given node, or `nil` if none exists.
    func gridNode(for mapNode: MapNode? = nil) -> GridNode? {
        cameraNode
            .children
            .first { ($0 as? GridNode)?.mapNode == mapNode } as? GridNode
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
            let newSelectionNode = SelectionNode()
            cameraNode.addChild(newSelectionNode)
            selectionNode = newSelectionNode
        }

        selectionNode?.rect = selectedFrame ?? .zero

        return selectionNode
    }

    // MARK: - Responder

    /// Location of mouseDown event.
    private var mouseDownLocation: CGPoint?

    /// Key of token mouseDown event occurred within.
    private var mouseDownKey: Dungeon.Key?

    /// Distance of last mouseDragged event from ``mouseDownLocation`` in scene coordinates.
    private var lastDragMovement: CGSize?

    override func mouseDown(with event: NSEvent) {
        let location = event.location(in: self)
        mouseDownLocation = location
        mouseDownKey = node(at: location, withType: TokenNode.self)?.key

        let operation = SelectNode.Operation(modifierFlags: event.modifierFlags)
        let selectionNode = node(at: location, withType: SelectionNode.self)

        if operation != .replace || (selectionNode == nil && mouseDownKey == nil)
            || cameraNode.childNode(withType: SelectNode.self) != nil
        {
            // Begin a selection box anytime ⌘ or ⌘ ⇧ are held down, or when the mouse down event occurs outside of
            // the existing selection box and not on something selectable.
            cameraNode.updateNode(default: SelectNode())
                .mouseDown(with: event)
        } else if selectionNode == nil, let mouseDownKey {
            // When the mouse down event occurs on something selectable outside the existing selection box, replace
            // the selection with it, and continue handling events with the new selection.
            dungeon.select([mouseDownKey])
        }
    }

    override func mouseDragged(with event: NSEvent) {
        if let selectNode = cameraNode.childNode(withType: SelectNode.self) {
            selectNode.mouseDragged(with: event)
        } else if let mouseDownLocation {
            // Delay considering a token dragged until it's moved at least a single point, otherwise a slightly
            // enthusiastic tap can snap a token to the grid unintentionally.
            let dragMovement = event.location(in: self) - mouseDownLocation
            guard lastDragMovement != nil || dragMovement.maxMagnitude >= 1 else { return }

            // Save the mouse movement before constraining so we can toggle back and forth with ⌥ without
            // having to wiggle the mouse.
            lastDragMovement = dragMovement

            dragSelection(by: dragMovement, for: event)
        }
    }

    /// Returns the movement of a drag, snapped to the grid.
    /// - Parameters:
    ///   - movement: Movement of the mouse since the drag began.
    ///   - event: Event of the drag, for its modifier keys.
    /// - Returns: Movement to apply to the selection.
    private func snapMovement(_ movement: CGSize, for event: NSEvent) -> CGSize {
        // Snap dragging to the grid, unless ⌥ is being held.
        // What we snap to the grid depends on the mouse down location, if on a token we snap that token to the grid
        // with everything else making the same relative movement, otherwise we snap the movement itself to multiples
        // of the grid size.
        if event.modifierFlags.contains(.option) {
            movement
        } else if let mouseDownKey, let mouseDownToken = dungeon.tokens[mouseDownKey] {
            CGRect(origin: mouseDownToken.position + movement, bounds: mouseDownToken.size)
                .snapTo(dungeon.gridSize)
                - mouseDownToken.position
        } else {
            movement.rounded(toMultipleOf: dungeon.gridSize)
        }
    }

    /// Move the nodes of the selected tokens for a drag.
    /// - Parameters:
    ///   - dragMovement: Movement of the mouse since the drag began.
    ///   - event: Event of the drag, for its modifier keys.
    private func dragSelection(by dragMovement: CGSize, for event: NSEvent) {
        let movement = snapMovement(dragMovement, for: event)

        for key in dungeon.selection {
            guard let token = dungeon.tokens[key],
                  let tokenNode = childNode(withName: key.nodeName) else { continue }

            tokenNode.position = token.position + movement
        }
    }

    override func mouseUp(with event: NSEvent) {
        if let selectNode = cameraNode.childNode(withType: SelectNode.self) {
            selectNode.mouseUp(with: event)
            selectNode.removeFromParent()
        } else if let lastDragMovement {
            dungeon.moveTokens(dungeon.selection,
                               by: snapMovement(lastDragMovement, for: event))
        }

        mouseDownLocation = nil
        mouseDownKey = nil
        lastDragMovement = nil
    }

    override func mouseCancelled(with event: NSEvent) {
        if let selectNode = cameraNode.childNode(withType: SelectNode.self) {
            selectNode.mouseCancelled(with: event)
            selectNode.removeFromParent()
        } else if lastDragMovement != nil {
            for key in dungeon.selection {
                guard let token = dungeon.tokens[key],
                      let tokenNode = childNode(withName: key.nodeName) as? TokenNode else { continue }

                tokenNode.position = token.position
            }
        }

        mouseDownLocation = nil
        mouseDownKey = nil
        lastDragMovement = nil
    }

    override func flagsChanged(with event: NSEvent) {
        guard let lastDragMovement else { return }
        dragSelection(by: lastDragMovement, for: event)
    }

    override func keyDown(with event: NSEvent) {
        let keyCode = Int(event.keyCode)
        let keyModifierFlags = event.keyModifierFlags.subtracting([.capsLock])

        // Arrow keys move selection by grid squares.
        switch keyCode {
        case kVK_LeftArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: -dungeon.gridSize.width, height: 0))
        case kVK_RightArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: dungeon.gridSize.width, height: 0))
        case kVK_UpArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: 0, height: dungeon.gridSize.height))
        case kVK_DownArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            dungeon.moveTokens(dungeon.selection,
                               by: CGSize(width: 0, height: -dungeon.gridSize.height))
        default: break
        }
    }
}

extension DungeonScene {
    /// Z positions assigned to nodes.
    ///
    /// Cases are in drawing order, from back to front.
    enum ZPosition: CGFloat {
        /// Dungeon grid.
        case grid

        /// Maps.
        case maps

        /// Grids of maps being scaled.
        case mapGrids

        /// Tokens.
        case tokens
        #if DEBUG

        /// Debugging nodes.
        case debug
        #endif

        /// User interface, such as the selection.
        case ui
    }
}
