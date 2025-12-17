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
              let camera = scene?.camera else { return }

        let currentMouseLocation: CGPoint = event.locationInWindow
        let delta = CGPoint(
            x: currentMouseLocation.x - lastMouseLocation.x,
            y: currentMouseLocation.y - lastMouseLocation.y
        )
        
        // Account for the camera scale to maintain a consistent drag speed.
        let scaledDelta = CGPoint(
            x: delta.x * camera.xScale,
            y: delta.y * camera.yScale
        )

        camera.position = CGPoint(
            x: camera.position.x - scaledDelta.x,
            y: camera.position.y - scaledDelta.y
        )
        
        self.lastMouseLocation = currentMouseLocation
    }
    
    override func mouseUp(with event: NSEvent) {
        isDragging = false
        lastMouseLocation = nil
    }
    
    // MARK: Trackpad Scrolling
        
    override func scrollWheel(with event: NSEvent) {
        guard let camera = scene?.camera else { return }

        // Because we're panning, we need to invert the Y delta to give the correct macOS feel.
        let delta = CGPoint(
            x: event.scrollingDeltaX,
            y: -event.scrollingDeltaY
        )
        
        // Account for the camera scale to maintain a consistent drag speed.
        let scaledDelta = CGPoint(
            x: delta.x * camera.xScale,
            y: delta.y * camera.yScale
        )

        camera.position = CGPoint(
            x: camera.position.x - scaledDelta.x,
            y: camera.position.y - scaledDelta.y
        )
    }
    
    // MARK: Trackpad Zooming
    
    override func magnify(with event: NSEvent) {
        guard let camera = scene?.camera else { return }

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out.
        // SpriteKit camera uses a scale where a larger magnification is a smaller camera scale.
        let scaleFactor: CGFloat = 1.0 - event.magnification
        
        camera.setScale(camera.xScale * scaleFactor)
    }
    
    // MARK: - Keyboard Panning
    
    private var pressedKeys: Set<UInt16> = []
    private var keyboardPanningTimer: Timer?
    private let keyboardPanningSpeed: CGFloat = 10.0

    override func keyDown(with event: NSEvent) {
        pressedKeys.insert(event.keyCode)
        
        // Use a timer to repeatedly scroll while the key is held down.
        if keyboardPanningTimer == nil {
            keyboardPanningTimer = Timer.scheduledTimer(withTimeInterval: 1/60, repeats: true) { [weak self] _ in
                guard let camera = self?.scene?.camera,
                      let pressedKeys = self?.pressedKeys,
                      let keyboardPanningSpeed = self?.keyboardPanningSpeed else { return }
                
                // Use WASD to pan the camera.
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

                // Account for the camera scale to maintain a consistent panning speed.
                let scaledDelta = CGPoint(
                    x: delta.x * camera.xScale,
                    y: delta.y * camera.yScale
                )
                
                camera.position = CGPoint(
                    x: camera.position.x - scaledDelta.x,
                    y: camera.position.y - scaledDelta.y
                )
            }
        }
    }

    override func keyUp(with event: NSEvent) {
        pressedKeys.remove(event.keyCode)
        
        // Stop the panning timer if no keys pressed.
        if pressedKeys.isEmpty {
            keyboardPanningTimer?.invalidate()
            keyboardPanningTimer = nil
        }
    }
}
