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
            print("size ← \(view.frame.size)")
            size = view.frame.size
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        print("🪟 didChangeSize")

        if size != oldSize {
            print("size = \(size)")
            drawGrids()
            updateView()
        }
    }

    var safeAreaInsets: NSDirectionalEdgeInsets = NSDirectionalEdgeInsetsZero
    var safeArea: CGRect = .zero
    var fittedArea: CGRect = .zero

    func updateInsets(insets: NSDirectionalEdgeInsets) {
        print("🪟 updateInsets")

        if safeAreaInsets.leading != insets.leading
            || safeAreaInsets.trailing != insets.trailing
            || safeAreaInsets.top != insets.top
            || safeAreaInsets.bottom != insets.bottom
        {
            print("safeAreaInsets ← \(insets)")
            safeAreaInsets = insets
            updateView()
        }
    }

    func updateView() {
        print("🪟 updateView")
        print("size = \(size)")
        print("safeAreaInsets = \(safeAreaInsets)")

        safeArea = CGRect(x: safeAreaInsets.leading,
                          y: safeAreaInsets.top,
                          width: size.width - safeAreaInsets.leading - safeAreaInsets.trailing,
                          height: size.height - safeAreaInsets.top - safeAreaInsets.bottom)
        print("safeArea ← \(safeArea)")

        // Ideally we'd use the safe area for fitting content, with the camera center in the center of the safe area, rather than the view.
        // Unfortunately it doesn't seem that there's any way to get SpriteKit to do that, the camera is fixed at the view center.
        fittedArea = CGRect(x: max(safeAreaInsets.leading, safeAreaInsets.trailing),
                            y: max(safeAreaInsets.top, safeAreaInsets.bottom),
                            width: size.width - max(safeAreaInsets.leading, safeAreaInsets.trailing) * 2,
                            height: size.height - max(safeAreaInsets.top, safeAreaInsets.bottom) * 2)
        print("fittedArea ← \(fittedArea)")

        updateEditor()
    }

    // MARK: - Scene

    var contentFrame: CGRect = .zero

    func updateScene() {
        print("👨🏼‍💻 updateScene")

        defer { print("") }
        contentFrame = .zero
        for map in dungeon.maps {
            let node = updateMap(map)
            let frame = node.calculateAccumulatedFrame()
            print("🗺️ \(node.name!)")
            print("frame = \(frame)")
            contentFrame = contentFrame.union(node.calculateAccumulatedFrame())
            print("contentFrame ← \(contentFrame)")
        }

        for token in dungeon.tokens {
            let node = updateToken(token)
            let frame = node.calculateAccumulatedFrame()
            print("🧌 \(node.name!)")
            print("frame = \(frame)")
            contentFrame = contentFrame.union(node.calculateAccumulatedFrame())
            print("contentFrame ← \(contentFrame)")
        }

        if let camera {
            let transform = CGAffineTransform.identity
                .translatedBy(x: contentFrame.midX, y: contentFrame.midY)
                .rotated(by: -camera.zRotation)
                .translatedBy(x: -contentFrame.midX, y: -contentFrame.midY)

            contentFrame = contentFrame.applying(transform)
            print("contentFrame ← \(contentFrame)")


            updateEditor()
        }
    }

    func updateMap(_ map: Asset) -> SKNode {
        let name = map.id.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()

        let node: SKNode
        if let childNode = childNode(withName: name) {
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
                let tempURL = URL.temporaryDirectory.appending(path: map.id.uuidString + "." + map.contentType.preferredFilenameExtension!)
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
            node.position = .zero
            node.zPosition = zPositionOfMaps

            if node.userData == nil {
                node.userData = [:]
            }
            node.userData!["map"] = map

            addChild(node)
            addGrid(for: node)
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
            spriteNode.size = CGSize(width: gridSize.width * CGFloat(token.creature.gridSquares),
                                     height: gridSize.height * CGFloat(token.creature.gridSquares))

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
        addChild(cameraNode)
        camera = cameraNode

        addGridForCamera()
    }

    /// Set camera parameters.
    /// - Parameters:
    ///   - position: New position for the camera, or `nil` to leave unchanged.
    ///   - moveBy: Offset to move the camera position by, or `nil` to leave unchanged.
    ///   - scale: New scale for the camera, or `nil` to leave unchanged.
    ///   - scaleBy: Factor to scale the camera by, or `nil` to leave unchanged.
    ///   - rotation: New rotation for the camera, or `nil` to leave unchanged.
    ///   - rotateBy: Angle to rotate the camera by, or `nil` to leave unchanged.
    ///
    /// Parameters are applied in argument order.
    /// Updates view state after call.
    func setCamera(position: CGPoint? = nil,
                   moveBy offset: CGPoint? = nil,
                   scale: CGFloat? = nil,
                   scaleBy factor: CGFloat? = nil,
                   rotation: CGFloat? = nil,
                   rotateBy angle: CGFloat? = nil)
    {
        guard let camera else { return }

        if let scale {
            print("📏 ← (\(scale), \(scale))")
            camera.setScale(scale)
        }
        if let factor {
            print("📏 ← (\(camera.xScale), \(camera.yScale)) * \(factor)")
            camera.setScale(camera.xScale * factor)
        }

        if let position {
            print("🎥 ← \(position)")
            camera.position = position
        }
        if let offset {
            print("🎥 ← \(camera.position) + \(offset)")
            camera.position = CGPoint(x: camera.position.x + offset.x,
                                      y: camera.position.y + offset.y)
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
        print("📏 (\(camera.xScale), \(camera.yScale))")
        print("📐 \(camera.zRotation)")

        drawGrids()
        updateEditor()
    }

    // MARK: Grid

    /// Size of the grid in this node's coordinate system.
    ///
    /// Each grid square represents a 5 ft square.
    let gridSize = CGSize(width: 50.0, height: 50.0)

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
        let offset = CGPoint(
            x: point.x.truncatingRemainder(
                dividingBy: gridSize.width * multiple,
            ),
            y: point.y.truncatingRemainder(
                dividingBy: gridSize.height * multiple,
            ),
        )
        return CGPoint(
            x: point.x - offset.x,
            y: point.y - offset.y,
        )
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

    // MARK: Editor

    let zoomScaleFactor: CGFloat = 0.75

    var fittedScale: CGFloat = .zero

    func performEditorCommands() {
        guard let editor else { return }

        while !editor.commands.isEmpty {
            switch editor.commands.removeFirst() {
            case .zoomIn:
                setCamera(scaleBy: zoomScaleFactor)
            case .zoomOut:
                setCamera(scaleBy: 1 / zoomScaleFactor)
            case .zoomToFit:
                setCamera(position: .zero,
                          scale: fittedScale)
            case .zoomToActualSize:
                setCamera(scale: 1.0)
            case .rotateLeft:
                setCamera(rotateBy: -.pi / 4)
            case .rotateRight:
                setCamera(rotateBy: .pi / 4)
            }
        }
    }

    func updateEditor() {
        guard let editor, let camera else { return }
        print("👨🏼‍💻 updateEditor")

        print("contentFrame = \(contentFrame)")
        print("fittedArea = \(fittedArea)")
        fittedScale = max(
            contentFrame.size.width / fittedArea.width,
            contentFrame.size.height / fittedArea.height,
        )
        print("fittedScale ← \(fittedScale)")

        editor.isActualSize = abs(camera.xScale - 1.0) < 0.01
        editor.isFitted = (abs(camera.xScale - fittedScale) < 0.01
            && abs(camera.position.x) < 0.01
            && abs(camera.position.y) < 0.01)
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
            // Use the mouse down location in scene space to find the map, but then record the location in that map's space since that's what we'll be drawing on.
            guard let map = map(at: event.location(in: self)),
                  let grid = grid(for: map)
            else { break }

            dragState = .grid(grid)

            grid.drawnGrid = CGRect(origin: event.location(in: map),
                                    size: .zero)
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
            // The delta of movement since the last event in the camera's co-ordinate space, converted to the scene, gives the correct new location for the camera.
            guard let camera else { return }

            let currentMouseLocation: CGPoint = event.location(in: camera)
            let delta = CGPoint(
                x: lastMouseLocation.x - currentMouseLocation.x,
                y: lastMouseLocation.y - currentMouseLocation.y,
            )

            setCamera(position: convert(delta, from: camera))

            self.dragState = .hand(currentMouseLocation)
        case let .grid(grid):
            // The total delta of movement since the original event, in the map's co-ordinate space, gives us the desired grid size.
            let currentMouseLocation: CGPoint = event.location(in: grid.node!)
            var mouseMovement = CGSize(
                width: currentMouseLocation.x - grid.drawnGrid!.origin.x,
                height: currentMouseLocation.y - grid.drawnGrid!.origin.y,
            )

            // Constrain to a square, maintaining direction, unless ⌥ is being held.
            if !event.modifierFlags.contains(.option) {
                mouseMovement = CGSize(
                    width: lowestMagnitude(retainingSignOf: mouseMovement.width, limitedTo: mouseMovement.height),
                    height: lowestMagnitude(retainingSignOf: mouseMovement.height, limitedTo: mouseMovement.width),
                )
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
        defer { print("") }

        switch dragState {
        case .hand: break
        case let .grid(grid):
            if let rect = grid.drawnGrid,
               let node = grid.node,
               min(abs(rect.size.width), abs(rect.size.height)) > 0
            {
                // Calculate the ratio of the grid size to the drawn grid size, this gives us the factor to scale the node by.
                let scaleFactor = CGSize(width: gridSize.width / abs(rect.size.width),
                                         height: gridSize.height / abs(rect.size.height))

                // Calculate the offset of the new zero point in the node's own co-ordinate space, using the drawn grid size, then apply the scale factor to get an offset we should move it by.
                // This isn't the same as node.convert() because that includes the node's current position too.
                let offset = CGPoint(x: rect.origin.x.truncatingRemainder(dividingBy: rect.size.width) * scaleFactor.width,
                                     y: rect.origin.y.truncatingRemainder(dividingBy: rect.size.height) * scaleFactor.height)

                // To give the illusion that we changed the grid, not the node, scale the camera by the change in the node's scale, and move it by the change in the node's position.
                let delta = convert(CGPoint(x: offset.x - node.position.x,
                                            y: offset.y - node.position.y), from: node.parent!)

                setCamera(moveBy: delta,
                          scaleBy: scaleFactor.width / node.xScale)

                // Scale and move the node.
                node.xScale = scaleFactor.width
                node.yScale = scaleFactor.height

                node.position = offset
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

        // Translate scrolling deltas (which move towards the bottom right) to the correct macOS feel for panning by inverting the X delta, to get the new location for the camera.
        let delta = CGPoint(
            x: -event.scrollingDeltaX,
            y: event.scrollingDeltaY,
        )

        setCamera(position: convert(delta, from: camera))
    }

    // MARK: Trackpad Zooming

    override func magnify(with event: NSEvent) {
        print("🖲️ magnify \(event.magnification)")

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out, while the camera uses a scale where a larger magnification is a smaller camera scale.
        let scaleFactor: CGFloat = 1.0 - event.magnification

        setCamera(scaleBy: scaleFactor)
    }

    // MARK: Keyboard Panning

    private var pressedKeys: Set<Int> = []
    private let keyboardPanningSpeed: CGFloat = 10.0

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
            // Use WASD to pan the camera, by calculating the delta of movement and translating from camera co-ordinate space to scene co-ordinate space to get the new location of the camera.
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
