//
//  DungeonSceneView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import Carbon.HIToolbox.Events
import SpriteKit

private struct KeyCode {
    static let a = UInt16(kVK_ANSI_A)
    static let d = UInt16(kVK_ANSI_D)
    static let s = UInt16(kVK_ANSI_S)
    static let w = UInt16(kVK_ANSI_W)
}

class DungeonSceneView: SKView {
    let dungeon: Dungeon
    let camera: Camera

    init(dungeon: Dungeon, camera: Camera, frame: NSRect = .zero) {
        self.dungeon = dungeon
        self.camera = camera

        super.init(frame: frame)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func presentScene(_ scene: SKScene?) {
        super.presentScene(scene)

        camera.cameraNode = scene?.camera
    }

    override func resize(withOldSuperviewSize oldSize: NSSize) {
        super.resize(withOldSuperviewSize: oldSize)

        camera.size = frame.size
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
              let lastMouseLocation else { return }

        let currentMouseLocation: CGPoint = event.locationInWindow
        let delta = CGPoint(
            x: currentMouseLocation.x - lastMouseLocation.x,
            y: currentMouseLocation.y - lastMouseLocation.y
        )

        camera.move(by: delta)

        self.lastMouseLocation = currentMouseLocation
    }

    override func mouseUp(with event: NSEvent) {
        isDragging = false
        lastMouseLocation = nil
    }

    // MARK: Trackpad Scrolling

    override func scrollWheel(with event: NSEvent) {
        // Because we're panning, we need to invert the Y delta to give the correct macOS feel.
        let delta = CGPoint(
            x: event.scrollingDeltaX,
            y: -event.scrollingDeltaY
        )

        camera.move(by: delta)
    }

    // MARK: Trackpad Zooming

    override func magnify(with event: NSEvent) {
        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out.
        // SpriteKit camera uses a scale where a larger magnification is a smaller camera scale.
        let scaleFactor: CGFloat = 1.0 - event.magnification

        camera.scale *= scaleFactor
    }

    // MARK: - Keyboard Panning

    private var pressedKeys: Set<UInt16> = []
    private let keyboardPanningSpeed: CGFloat = 10.0

    override func keyDown(with event: NSEvent) {
        pressedKeys.insert(event.keyCode)
    }

    override func keyUp(with event: NSEvent) {
        pressedKeys.remove(event.keyCode)
    }
}

extension DungeonSceneView: SKSceneDelegate {
    func didFinishUpdate(for scene: SKScene) {
        // Use WASD to pan the camera.
        if !pressedKeys.isEmpty {
            var delta = CGPoint.zero
            if pressedKeys.contains(KeyCode.w) {
                delta.y -= keyboardPanningSpeed
            }
            if pressedKeys.contains(KeyCode.s) {
                delta.y += keyboardPanningSpeed
            }
            if pressedKeys.contains(KeyCode.a) {
                delta.x += keyboardPanningSpeed
            }
            if pressedKeys.contains(KeyCode.d) {
                delta.x -= keyboardPanningSpeed
            }

            camera.move(by: delta)
        }
    }
}
