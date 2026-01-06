//
//  DungeonScene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import AVFoundation
import Carbon.HIToolbox.Events
import FifthEdition
import SpriteKit
import UniformTypeIdentifiers

class DungeonScene: SKScene {
    let dungeon: Dungeon
    let editor: Editor?

    let zPositionOfHoloGrid: CGFloat = -1
    let zPositionOfMaps: CGFloat = 0
    let zPositionOfMapGrids: CGFloat = 1
    let zPositionOfTokens: CGFloat = 2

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

    init(dungeon: Dungeon, editor: Editor? = nil, size: CGSize = .zero) {
        self.dungeon = dungeon
        self.editor = editor

        super.init(size: size)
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
        if size != view.frame.size {
            size = view.frame.size
            print("size ← \(view.frame.size)")
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        print("🪟 didChangeSize")

        if size != oldSize {
            print("size = \(size)")

            updateView()
        }
    }

    func updateInsets(insets: NSDirectionalEdgeInsets) {
        print("🪟 updateInsets")

        if safeAreaInsets != insets {
            safeAreaInsets = insets
            print("safeAreaInsets ← \(insets)")

            updateView()
        }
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

        if let editor, let camera {
            editor.isActualSize = camera.scale.isAlmostEqual(to: gridSize / displaySize, tolerance: 0.01)
            editor.isFitted = camera.scale.isAlmostEqual(to: fittedScale, tolerance: 0.01)
                && camera.position.isAlmostEqual(to: fittedPosition, tolerance: 0.01)
        }

        drawGrids()
    }

    // MARK: Scene

    func updateScene() {
        print("👨🏼‍💻 updateScene")

        contentFrame = .zero
        for map in dungeon.maps {
            let node = updateMap(map)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.union(node.calculateAccumulatedFrame())

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame)")
        }

        for token in dungeon.tokens {
            let node = updateToken(token)
            let frame = node.calculateAccumulatedFrame()
            contentFrame = contentFrame.union(node.calculateAccumulatedFrame())

            print("frame = \(frame)")
            print("contentFrame ← \(contentFrame)")
        }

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

    func updateMap(_ map: Map) -> SKNode {
        let name = map.id.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: AssetNode
        if let childNode = childNode(withName: name) as? AssetNode {
            node = childNode
        } else {
            print("🗺️ \(name)")
            print("name = \(map.name)")

            if map.contentType.isSubtype(of: .image) {
                // TODO: use the autosave cache URL rather than holding data
                let image = NSImage(data: map.data)!
                let texture = SKTexture(image: image)

                node = SKSpriteNode(texture: texture)
            } else if map.contentType.isSubtype(of: .movie) {
                // TODO: use the autosave cache when we have it
                let tempURL = URL.temporaryDirectory
                    .appending(path: map.id.uuidString + "." + map.contentType.preferredFilenameExtension!)
                print("\(tempURL)")
                try! map.data.write(to: tempURL)

                let playerItem = AVPlayerItem(url: tempURL)
                let player = AVQueuePlayer(playerItem: playerItem)
                let looper = AVPlayerLooper(player: player,
                                            templateItem: playerItem)

                let videoNode = SKVideoNode(avPlayer: player)
                videoNode.userData = [
                    "looper": looper,
                ]
                videoNode.play()

                node = videoNode
            } else {
                fatalError("Bad asset type")
            }

            node.name = name
            node.zPosition = zPositionOfMaps

            if node.userData == nil {
                node.userData = [:]
            }
            node.userData!["map"] = map

            addChild(node)
            addGrid(for: node)
        }

        if node.position != map.position {
            node.position = map.position
            print("scale ← \(node.scale)")
        }

        if node.scale != map.scale {
            node.scale = map.scale
            print("scale ← \(node.scale)")
        }

        if node.anchorPoint != map.anchorPoint {
            node.anchorPoint = map.anchorPoint
            print("anchorPoint ← \(node.anchorPoint)")
        }

        return node
    }

    func updateToken(_ token: Token) -> SKNode {
        let name = token.id.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: SKNode
        if let childNode = childNode(withName: name) {
            node = childNode
        } else {
            print("🧌 \(name)")
            print("name = \(token.name)")
            print("creature = \(token.creature.name!)")

            guard token.contentType.isSubtype(of: .image) else {
                fatalError("Not an image")
            }

            // TODO: use the autosave cache URL rather than holding data
            let image = NSImage(data: token.data)!
            let texture = SKTexture(image: image)

            let spriteNode = SKSpriteNode(texture: texture)
            spriteNode.anchorPoint = .zero
            // FIXME: size probably belongs with the token
            spriteNode.size = gridSize * CGFloat(token.creature.gridSquares)

            node = spriteNode
            node.name = name

            node.position = token.position
            node.zPosition = zPositionOfTokens

            node.userData = [
                "token": token,
            ]

            addChild(node)
        }

        return node
    }

    // MARK: Camera

    /// Adds the camera node to the scene.
    func addCamera() {
        let cameraNode = SKCameraNode()
        cameraNode.scale = gridSize / displaySize
        addChild(cameraNode)
        camera = cameraNode

        addGridForCamera()
    }

    /// Set camera parameters.
    /// - Parameters:
    ///   - position: New position for the camera, or `nil` to leave unchanged.
    ///   - moveBy: Vector to move the camera position by, or `nil` to leave unchanged.
    ///   - scale: New scale for the camera, or `nil` to leave unchanged.
    ///   - scaleBy: Factor to scale the camera by, or `nil` to leave unchanged.
    ///   - rotation: New rotation for the camera, or `nil` to leave unchanged.
    ///   - rotateBy: Angle to rotate the camera by, or `nil` to leave unchanged.
    ///
    /// Parameters are applied in argument order.
    /// Updates view state after call.
    func setCamera(position: CGPoint? = nil,
                   moveBy vector: CGSize? = nil,
                   scale: CGSize? = nil,
                   scaleBy factor: CGSize? = nil,
                   rotation: CGFloat? = nil,
                   rotateBy angle: CGFloat? = nil)
    {
        guard let camera else { return }

        if let scale {
            print("📏 ← \(scale)")
            camera.scale = scale
        }
        if let factor {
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

        if let rotation {
            print("📐 ← \(rotation)")
            camera.zRotation = rotation
        }
        if let angle {
            print("📐 ← \(camera.zRotation) + \(angle)")
            camera.zRotation += angle
        }

        print("🎥 \(camera.position)")
        print("📏 \(camera.scale)")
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
    func addGrid(for node: SKNode) {
        guard let camera else { return }

        let grid = GridNode(overlaying: node)
        grid.strokeColor = GridNode.overlayColor
        grid.zPosition = zPositionOfMapGrids
        camera.addChild(grid)

        grid.draw()
    }

    /// Adds an infinte scrolling grid attached to the camera.
    func addGridForCamera() {
        guard let camera else { return }

        let grid = GridNode()
        grid.strokeColor = GridNode.holodeckColor
        grid.zPosition = zPositionOfHoloGrid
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

    // MARK: Maps

    /// Returns the map node at the point in this node’s coordinate system.
    /// - Parameter point: Point in this node’s coordinate system.
    /// - Returns: Map node at that point or `nil` if none was found.
    func map(at point: CGPoint) -> SKNode? {
        nodes(at: point)
            .first { $0.userData?["map"] != nil }
    }

    func performEditorCommands() {
        guard let editor else { return }

        while !editor.commands.isEmpty {
            switch editor.commands.removeFirst() {
            case .zoomIn:
                setCamera(scaleBy: zoomScaleFactor)
            case .zoomOut:
                setCamera(scaleBy: .square(1) / zoomScaleFactor)
            case .zoomToFit:
                setCamera(position: fittedPosition,
                          scale: fittedScale)
            case .zoomToActualSize:
                setCamera(scale: gridSize / displaySize)
            case .rotateLeft:
                setCamera(rotateBy: -.pi / 4)
            case .rotateRight:
                setCamera(rotateBy: .pi / 4)
            }
        }
    }

    // MARK: - Mouse Dragging

    enum DragState {
        case hand(CGPoint)
        case grid(GridNode)
    }

    var dragState: DragState?

    override func mouseDown(with event: NSEvent) {
        let tool = editor?.tool ?? .hand

        print("🖱️ Down \(event.locationInWindow)")
        switch tool {
        case .hand:
            // Record the mouse down location in camera space.
            guard let camera else { return }

            dragState = .hand(event.location(in: camera))
        case .grid:
            // Use the mouse down location in scene space to find the map, but then record the location in that map's
            // space since that's what we'll be drawing on.
            guard let map = map(at: event.location(in: self)),
                  let grid = grid(for: map)
            else { break }

            dragState = .grid(grid)

            grid.drawnGrid = CGRect(origin: event.location(in: map), size: .zero)
            grid.draw()
        default:
            break
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let dragState else { return }

        print("🖱️ Dragged \(event.locationInWindow)")
        switch dragState {
        case let .hand(lastMouseLocation):
            // The delta of movement since the last event in the camera's co-ordinate space, converted to a scene
            // coordinate, gives the correct new location for the camera.
            guard let camera else { return }

            let currentMouseLocation = event.location(in: camera)
            let delta = lastMouseLocation - currentMouseLocation

            setCamera(position: convert(.zero + delta, from: camera))

            self.dragState = .hand(currentMouseLocation)
        case let .grid(grid):
            // The total delta of movement since the original event, in the map's co-ordinate space, gives us the
            // desired grid size.
            let currentMouseLocation = event.location(in: grid.node!)
            var mouseMovement = currentMouseLocation - grid.drawnGrid!.origin

            // Constrain to a square, maintaining direction, unless ⌥ is being held.
            if !event.modifierFlags.contains(.option) {
                mouseMovement = mouseMovement.constrainedToSquare
            }

            grid.drawnGrid!.size = mouseMovement
            grid.draw()
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let dragState else { return }

        // TODO: releasing option doesn't release constraint
        // TODO: escape should cancel the drag

        print("🖱️ Up \(event.locationInWindow)")
        switch dragState {
        case .hand: break
        case let .grid(grid):
            if let rect = grid.drawnGrid,
               let node = grid.node as? AssetNode,
               let map = node.userData?["map"] as? Map,
               rect.size.minMagnitude > 0
            {
                // Calculate the ratio of the grid size to the drawn grid size, this gives us the factor to scale the
                // node by. The ratio between the new and old scales is also the amount to scale the camera by.
                map.scale = gridSize / abs(rect.size)
                setCamera(scaleBy: .square((map.scale / node.scale).max))

                // SKShapeNode changes .size when we scale it, but the coordinates are relative to the unscaled size,
                // and we need the actual size to calculate the anchor point.
                let actualSize = node.size / node.scale

                // Our coordinates are relative to the current anchor point, and we don't need to care about that just
                // to choose a new anchor point; but we don't just want any anchor point, we want the one closest to
                // the true center. That keeps maps within a grid square of their center position, stops them drifting
                // around, and makes housekeeping preventing overlap much easier.
                let oldOffset = (node.anchorPoint - CGPoint.center) * actualSize
                let newOffset = (rect.origin + oldOffset).truncatingRemainder(dividingBy: rect.size)

                map.anchorPoint = .center + newOffset / actualSize

                // The amount we need to move the camera is simply the amount we moved the anchor point, converted
                // from node coordinates to scene coordinates, but only after we've scaled it. So update the node
                // first.
                _ = updateMap(map)

                setCamera(moveBy: convert(oldOffset - newOffset, from: node))
            }

            grid.drawnGrid = nil
            grid.draw()
        }

        self.dragState = nil
    }

    // MARK: Trackpad Scrolling

    override func scrollWheel(with event: NSEvent) {
        guard let camera else { return }

        print("🖲️ scrollWheel \(event.scrollingDeltaX), \(event.scrollingDeltaY)")

        // Translate scrolling deltas (which move towards the bottom right) to the correct macOS feel for panning by
        // inverting the X delta, to get the new location for the camera.
        let delta = CGPoint(
            x: -event.scrollingDeltaX,
            y: event.scrollingDeltaY,
        )

        setCamera(position: convert(delta, from: camera))
    }

    // MARK: Trackpad Zooming

    override func magnify(with event: NSEvent) {
        print("🖲️ magnify \(event.magnification)")

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out, while the
        // camera uses a scale where a larger magnification is a smaller camera scale.
        setCamera(scaleBy: .square(1 - event.magnification))
    }

    // MARK: Keyboard Panning

    private var pressedKeys: Set<Int> = []
    private let keyboardPanningSpeed: CGFloat = 10

    override func keyDown(with event: NSEvent) {
        print("⌨️ keyDown \(event.keyCode) \(event.modifierFlags)")

        switch Int(event.keyCode) {
        // Use WASD to pan the camera,
        case kVK_ANSI_W, kVK_ANSI_A, kVK_ANSI_S, kVK_ANSI_D:
            pressedKeys.insert(Int(event.keyCode))
        // Home resets the camera to the origin;
        case kVK_Home:
            setCamera(position: .zero)
        // Tools.
        case kVK_Space: editor?.tool = .select
        case kVK_ANSI_V: editor?.tool = .hand
        case kVK_ANSI_G: editor?.tool = .grid
        case kVK_ANSI_R: editor?.tool = .room
        case kVK_ANSI_M: editor?.tool = .measure
        // Areas of Effect.
        case kVK_ANSI_O: editor?.tool = .effect(.sphere)
        case kVK_ANSI_E: editor?.tool = .effect(.emanation)
        case kVK_ANSI_Y: editor?.tool = .effect(.cylinder)
        case kVK_ANSI_U: editor?.tool = .effect(.cube)
        case kVK_ANSI_L: editor?.tool = .effect(.line)
        case kVK_ANSI_I: editor?.tool = .effect(.lineOfSight)
        case kVK_ANSI_C: editor?.tool = .effect(.cone)
        default:
            super.keyDown(with: event)
        }
    }

    override func keyUp(with event: NSEvent) {
        print("⌨️ keyUp \(event.keyCode) \(event.modifierFlags)")

        if let index = pressedKeys.firstIndex(of: Int(event.keyCode)) {
            pressedKeys.remove(at: index)
        } else {
            super.keyUp(with: event)
        }
    }

    override func update(_: TimeInterval) {
        if !pressedKeys.isEmpty,
           let camera
        {
            // Use WASD to pan the camera, by calculating the delta of movement and translating from camera co-ordinate
            // space to scene co-ordinate space to get the new location of the camera.
            var delta = CGPoint.zero
            if pressedKeys.contains(kVK_ANSI_W) {
                delta.y += keyboardPanningSpeed
            }
            if pressedKeys.contains(kVK_ANSI_S) {
                delta.y -= keyboardPanningSpeed
            }
            if pressedKeys.contains(kVK_ANSI_A) {
                delta.x -= keyboardPanningSpeed
            }
            if pressedKeys.contains(kVK_ANSI_D) {
                delta.x += keyboardPanningSpeed
            }

            setCamera(position: convert(delta, from: camera))
        }
    }
}
