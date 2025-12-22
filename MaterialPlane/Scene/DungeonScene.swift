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
    let viewport: Viewport

    init(dungeon: Dungeon, viewport: Viewport, size: CGSize = .zero) {
        self.dungeon = dungeon
        self.viewport = viewport

        super.init(size: size)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func sceneDidLoad() {
        let cameraNode = SKCameraNode()
        addChild(cameraNode)
        camera = cameraNode
    }

    override func didMove(to view: SKView) {
        // Fill the view, and resize the scene to fill it.
        size = view.frame.size
        scaleMode = .resizeFill
    }

    override func didChangeSize(_ oldSize: CGSize) {
        viewport.size = size
    }

    func updateNodes() {
        if let camera = camera {
            camera.position = viewport.position
            camera.setScale(viewport.scale)
        }

        if childNode(withName: "map") == nil,
           let mapURL = dungeon.mapUrl,
           let fileType = UTType(filenameExtension: mapURL.pathExtension) {
            guard mapURL.startAccessingSecurityScopedResource() else {
                // FIXME: Don't crash here
                fatalError("Can't access the map")
            }

            if fileType.isSubtype(of: .image) {
                guard let data = try? Data(contentsOf: mapURL),
                      let image = NSImage(data: data) else {
                    // FIXME: Don't crash here
                    fatalError("Couldn't load image data")
                }

                let texture = SKTexture(image: image)
                let map = SKSpriteNode(texture: texture)
                map.name = "map"

                addChild(map)
            } else if fileType.isSubtype(of: .movie) {
                let playerItem = AVPlayerItem(url: mapURL)
                let player = AVQueuePlayer(playerItem: playerItem)
                let looper = AVPlayerLooper(player: player, templateItem: playerItem)

                let map = SKVideoNode(avPlayer: player)
                map.name = "map"
                map.userData = ["looper": looper]

                addChild(map)
                map.play()
            } else {
                // FIXME: Don't crash here
                fatalError("Unknown type of URL: \(fileType)")
            }

            mapURL.stopAccessingSecurityScopedResource()
        }
    }

    // MARK: Mouse Dragging

    private var isDragging = false
    private var lastMouseLocation: CGPoint?

    override func mouseDown(with event: NSEvent) {
        isDragging = true
        lastMouseLocation = event.locationInWindow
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

        // Explicitly set the camera in case the viewport update doesn't apply before we convert from camera space again.
        camera.position = convert(delta, from: camera)
        viewport.position = camera.position

        self.lastMouseLocation = currentMouseLocation
    }

    override func mouseUp(with event: NSEvent) {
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

        // Explicitly set the camera in case the viewport update doesn't apply before we convert from camera space again.
        camera.position = convert(delta, from: camera)
        viewport.position = camera.position
    }

    // MARK: Trackpad Zooming

    override func magnify(with event: NSEvent) {
        guard let camera else { return }

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out, while the camera uses a scale where a larger magnification is a smaller camera scale.
        let scaleFactor: CGFloat = 1.0 - event.magnification

        viewport.scale = camera.xScale * scaleFactor
    }

    // MARK: - Keyboard Panning

    private var pressedKeys: Set<Int> = []
    private let keyboardPanningSpeed: CGFloat = 10.0

    override func keyDown(with event: NSEvent) {
        pressedKeys.insert(Int(event.keyCode))
    }

    override func keyUp(with event: NSEvent) {
        pressedKeys.remove(Int(event.keyCode))
    }

    override func update(_ currentTime: TimeInterval) {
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

            // Explicitly set the camera in case the viewport update doesn't apply before we convert from camera space again.
            camera.position = convert(delta, from: camera)
            viewport.position = camera.position
        }
    }
}
