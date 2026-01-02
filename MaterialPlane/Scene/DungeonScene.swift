//
//  DungeonScene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import AVFoundation
import Carbon.HIToolbox.Events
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
        let cameraNode = SKCameraNode()
        addChild(cameraNode)
        camera = cameraNode

        // HoloGrid is attached to the camera node and redrawn when it updates to give the illusion of an infinite grid.
        let grid = GridNode()
        grid.strokeColor = GridNode.holodeckColor
        grid.zPosition = zPositionOfHoloGrid
        cameraNode.addChild(grid)
    }

    override func didMove(to view: SKView) {
        // Fill the view, and resize the scene to fill it.
        size = view.frame.size
        scaleMode = .resizeFill
    }

    override func didChangeSize(_: CGSize) {
        updateGrid()
        updateEditor()
    }

    // MARK: - Scene

    func updateScene() {
        if childNode(withName: "map") == nil,
           let mapURL = dungeon.mapUrl,
           let fileType = UTType(filenameExtension: mapURL.pathExtension)
        {
            guard mapURL.startAccessingSecurityScopedResource() else {
                // FIXME: Don't crash here
                fatalError("Can't access the map")
            }

            if fileType.isSubtype(of: .image) {
                guard let data = try? Data(contentsOf: mapURL),
                      let image = NSImage(data: data)
                else {
                    // FIXME: Don't crash here
                    fatalError("Couldn't load image data")
                }

                let texture = SKTexture(image: image)
                let map = SKSpriteNode(texture: texture)

                map.name = "map"
                map.zPosition = zPositionOfMaps

                addChild(map)

                // Attach a grid to the map, drawn in camera space, and superimposed on top.
                let grid = GridNode(map: map)
                grid.strokeColor = GridNode.overlayColor
                grid.zPosition = zPositionOfMapGrids
                camera!.addChild(grid)

            } else if fileType.isSubtype(of: .movie) {
                let playerItem = AVPlayerItem(url: mapURL)
                let player = AVQueuePlayer(playerItem: playerItem)
                let looper = AVPlayerLooper(
                    player: player,
                    templateItem: playerItem
                )

                let map = SKVideoNode(avPlayer: player)

                // The node doesn't have a size until the video is loaded, so this is a bit of a hack to force an update when it is. This will be a lot easier once we move the AVAsset into the model.
                //                let observer = playerItem.observe(\.presentationSize) { [weak self] item, _ in
                //                    map.size = item.presentationSize
                //                    self?.viewport.contentFrame = map.calculateAccumulatedFrame()
                //                }

                map.name = "map"
                map.zPosition = zPositionOfMaps

                map.userData = [
                    "looper": looper,
                    //                    "observer": observer
                ]

                addChild(map)
                map.play()

                // Attach a grid to the map, drawn in camera space, and superimposed on top.
                let grid = GridNode(map: map)
                grid.strokeColor = GridNode.overlayColor
                grid.zPosition = zPositionOfMapGrids
                camera!.addChild(grid)
            } else {
                // FIXME: Don't crash here
                fatalError("Unknown type of URL: \(fileType)")
            }

            mapURL.stopAccessingSecurityScopedResource()
        }

        if let camera {
            let insets = view!.safeAreaInsets
            let safeSize = CGSize(
                width: size.width - insets.left - insets.right,
                height: size.height - insets.top - insets.bottom
            )

            // FIXME: Calculate more than just the map, but don't include the camera.
            let contentFrame =
                childNode(withName: "map")?.calculateAccumulatedFrame() ?? frame
            let transform = CGAffineTransform(
                translationX: contentFrame.midX,
                y: contentFrame.midY
            )
            .rotated(by: -camera.zRotation)
            .translatedBy(x: -contentFrame.midX, y: -contentFrame.midY)

            let fittedFrame = contentFrame.applying(transform)
            fittedScale = max(
                fittedFrame.size.width / safeSize.width,
                fittedFrame.size.height / safeSize.height
            )

            let insetAdjustment = CGPoint(
                x: (insets.right - insets.left) / 2 * fittedScale,
                y: (insets.top - insets.bottom) / 2 * fittedScale
            )

            fittedPosition = CGPoint(
                x: fittedFrame.origin.x + fittedFrame.size.width / 2
                    + insetAdjustment.x,
                y: fittedFrame.origin.y + fittedFrame.size.height / 2
                    + insetAdjustment.y
            )
        }
    }

    // MARK: Grid

    let gridSize: CGFloat = 50.0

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
        let offset = CGPoint(x: point.x.truncatingRemainder(dividingBy: gridSize * multiple),
                             y: point.y.truncatingRemainder(dividingBy: gridSize * multiple))
        return CGPoint(x: point.x - offset.x,
                       y: point.y - offset.y)
    }

    func updateGrid() {
        guard let camera else { return }

        for node in camera.children {
            if let grid = node as? GridNode {
                grid.update()
            }
        }
    }

    // MARK: Editor

    let zoomScaleFactor: CGFloat = 0.75

    var fittedPosition: CGPoint = .zero
    var fittedScale: CGFloat = .zero

    func performEditorCommands() {
        guard let editor, let camera else { return }

        while !editor.commands.isEmpty {
            switch editor.commands.removeFirst() {
            case .zoomIn:
                camera.setScale(camera.xScale * zoomScaleFactor)
            case .zoomOut:
                camera.setScale(camera.xScale / zoomScaleFactor)
            case .zoomToFit:
                camera.position = fittedPosition
                camera.setScale(fittedScale)
            case .zoomToActualSize:
                camera.setScale(1.0)
            case .rotateLeft:
                camera.zRotation -= .pi / 4
            case .rotateRight:
                camera.zRotation += .pi / 4
            }
        }

        updateGrid()
        updateEditor()
    }

    func updateEditor() {
        guard let editor, let camera else { return }

        editor.isActualSize = abs(camera.xScale - 1.0) < 0.01
        editor.isFitted =
            (abs(camera.position.x - fittedPosition.x) < 0.01
                && abs(camera.position.y - fittedPosition.y) < 0.01
                && abs(camera.xScale - fittedScale) < 0.01)
    }

    // MARK: - Mouse Dragging

    private var isDragging = false
    private var lastMouseLocation: CGPoint?

    override func mouseDown(with event: NSEvent) {
        if editor?.tool ?? .hand == .hand {
            isDragging = true
            lastMouseLocation = event.locationInWindow
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard isDragging,
              let lastMouseLocation,
              let camera else { return }

        // The delta of movement in the camera's co-ordinate space, converted to the scene, gives the correct new location for the camera.
        let currentMouseLocation: CGPoint = event.locationInWindow
        let delta = CGPoint(
            x: lastMouseLocation.x - currentMouseLocation.x,
            y: lastMouseLocation.y - currentMouseLocation.y
        )

        camera.position = convert(delta, from: camera)

        updateGrid()
        updateEditor()

        self.lastMouseLocation = currentMouseLocation
    }

    override func mouseUp(with _: NSEvent) {
        isDragging = false
        lastMouseLocation = nil
    }

    // MARK: Trackpad Scrolling

    override func scrollWheel(with event: NSEvent) {
        guard let camera else { return }

        // Translate scrolling deltas (which move towards the bottom right) to the correct macOS feel for panning by inverting the X delta, to get the new location for the camera.
        let delta = CGPoint(
            x: -event.scrollingDeltaX,
            y: event.scrollingDeltaY
        )

        camera.position = convert(delta, from: camera)

        updateGrid()
        updateEditor()
    }

    // MARK: Trackpad Zooming

    override func magnify(with event: NSEvent) {
        guard let camera else { return }

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out, while the camera uses a scale where a larger magnification is a smaller camera scale.
        let scaleFactor: CGFloat = 1.0 - event.magnification

        camera.setScale(camera.xScale * scaleFactor)

        updateGrid()
        updateEditor()
    }

    // MARK: Keyboard Panning

    private var pressedKeys: Set<Int> = []
    private let keyboardPanningSpeed: CGFloat = 10.0

    override func keyDown(with event: NSEvent) {
        switch Int(event.keyCode) {
        // Use WASD to pan the camera,
        case kVK_ANSI_W, kVK_ANSI_A, kVK_ANSI_S, kVK_ANSI_D:
            pressedKeys.insert(Int(event.keyCode))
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

            camera.position = convert(delta, from: camera)

            updateGrid()
            updateEditor()
        }
    }
}
