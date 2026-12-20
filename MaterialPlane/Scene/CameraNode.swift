//
//  CameraNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/22/26.
//

import Carbon.HIToolbox.Events
import SpriteKit

/// A node that determines which parts of the scene are visible within a view.
///
/// Extends the default SpriteKit camera node to support event handling.
final class CameraNode: SKCameraNode {
    /// Camera panning movement per frame.
    static let keyboardPanningSpeed: CGFloat = 10

    override var acceptsFirstResponder: Bool {
        get { true }
        set {}
    }

    override var isUserInteractionEnabled: Bool {
        get { (scene as? DungeonScene)?.role != .dungeonMaster }
        set {}
    }

    // MARK: Mouse

    /// Location of last mouse event in camera coordinates.
    private var lastMouseLocation: CGPoint?

    override func mouseDown(with event: NSEvent) {
        lastMouseLocation = event.location(in: self)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDragged(with:) called while CameraNode not in scene")
        }
        guard let lastMouseLocation else { return }

        // The delta of movement since the last event in camera coordinates, converted to scene coordinates, gives
        // the correct new location for the camera. Scene coordinates cannot be used directly since they would be
        // chasing the moving camera.
        let currentMouseLocation = event.location(in: self)
        let delta = lastMouseLocation - currentMouseLocation

        scene.setCamera(position: convert(.zero + delta, to: scene))

        self.lastMouseLocation = currentMouseLocation
    }

    override func mouseUp(with _: NSEvent) {
        lastMouseLocation = nil
    }

    override func mouseCancelled(with _: NSEvent) {
        lastMouseLocation = nil
    }

    // MARK: Keyboard

    /// Set of pressed keys that are panning the camera.
    private var pressedKeys: Set<Int> = []

    /// Set of pressed modifier flags that are panning the camera.
    private var pressedModifierFlags = NSEvent.ModifierFlags()

    override func keyDown(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("keyDown(with:) called while CameraNode not in scene")
        }

        let keyCode = Int(event.keyCode)
        pressedModifierFlags = event.keyModifierFlags.subtracting([.capsLock])

        switch keyCode {
        // Use WASD to pan the camera.
        case kVK_ANSI_W where pressedModifierFlags.isSubset(of: .control): fallthrough
        case kVK_ANSI_A where pressedModifierFlags.isSubset(of: .control): fallthrough
        case kVK_ANSI_S where pressedModifierFlags.isSubset(of: .control): fallthrough
        case kVK_ANSI_D where pressedModifierFlags.isSubset(of: .control):
            pressedKeys.insert(keyCode)
        // Home sets the scene camera.
        case kVK_Home where pressedModifierFlags.isSubset(of: .function):
            scene.setCamera(position: .zero)
        default: break
        }
    }

    override func keyUp(with event: NSEvent) {
        let keyCode = Int(event.keyCode)
        pressedKeys.remove(keyCode)
    }

    override func flagsChanged(with event: NSEvent) {
        // If modifier keys get changed, stop WASD panning so we don't get stuck.
        if !event.keyModifierFlags.subtracting([.capsLock]).symmetricDifference(pressedModifierFlags).isEmpty {
            pressedKeys.removeAll()
        }
    }

    /// Move the camera for the keys being held.
    /// - Parameter _: Current system time.
    func update(_: TimeInterval) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("update(_:) called while CameraNode not in scene")
        }

        if !pressedKeys.isEmpty {
            // Use WASD to pan the camera, by calculating the delta of movement and translating from camera coordinates
            // to scene coordinates to get the new location of the camera.
            var delta = CGPoint.zero
            if pressedKeys.contains(kVK_ANSI_W) {
                delta.y += Self.keyboardPanningSpeed
            }
            if pressedKeys.contains(kVK_ANSI_S) {
                delta.y -= Self.keyboardPanningSpeed
            }
            if pressedKeys.contains(kVK_ANSI_A) {
                delta.x -= Self.keyboardPanningSpeed
            }
            if pressedKeys.contains(kVK_ANSI_D) {
                delta.x += Self.keyboardPanningSpeed
            }

            if pressedModifierFlags.contains(.control) {
                scene.dungeon.cameras.player.moveBy(CGSize(width: delta.x, height: delta.y))
            } else {
                scene.setCamera(position: convert(delta, to: scene))
            }
        }
    }
}
