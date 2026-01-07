//
//  DungeonSceneView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import Carbon.HIToolbox.Events
import FifthEdition
import SpriteKit

class DungeonSceneView: SKView, SKSceneDelegate {
    override var scene: DungeonScene {
        super.scene as! DungeonScene
    }

    var viewDelegate: DungeonSceneViewDelegate?

    /// Active editing tool.
    ///
    /// The active editing tool receives events, and makes modifications to the scene.
    var tool: (any Tool)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        registerForDraggedTypes([.creature])
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func presentScene(_ scene: SKScene?) {
        scene?.delegate = self
        super.presentScene(scene)
    }

    func setTool(_ tool: Tool?) {
        print("🔨 \(tool.map { String(describing: type(of: $0)) } ?? "nil")")

        self.tool?.cancel(in: scene)
        self.tool = tool
    }

    // MARK: -

    private var pressedKeys: Set<Int> = []
    private let keyboardPanningSpeed: CGFloat = 10

    func update(_: TimeInterval, for _: SKScene) {
        guard let camera = scene.camera else { return }

        if !pressedKeys.isEmpty {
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

            scene.setCamera(position: scene.convert(delta, from: camera))
        }
    }

    override func becomeFirstResponder() -> Bool {
        print("🚒 becomeFirstResponder")
        return super.becomeFirstResponder()
    }

    override func resignFirstResponder() -> Bool {
        print("🚒 resignFirstResponder")
        return super.resignFirstResponder()
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        print("⌨️ keyDown \(event.keyCode) \(event.modifierFlags)")

        let keyCode = Int(event.keyCode)
        let modifierFlags = NSEvent.ModifierFlags(
            rawValue: event.modifierFlags.rawValue
                & NSEvent.ModifierFlags.deviceIndependentFlagsMask.rawValue)

        switch keyCode {
        // Use WASD to pan the camera, but only unmodified.
        case kVK_ANSI_W, kVK_ANSI_A, kVK_ANSI_S, kVK_ANSI_D:
            if modifierFlags.isSubset(of: [.capsLock]) {
                pressedKeys.insert(keyCode)
            } else {
                // Cancel that key and pass it on to the next responder.
                pressedKeys.remove(keyCode)
                super.keyDown(with: event)
            }
        // Escape cancels any in-progress tool activity, without changing the tool.
        case kVK_Escape:
            tool?.cancel(in: scene)

        // SwiftUI doesn't take part in the AppKit responder chain, but defers to it; so once DungeonSceneView
        // becomes the first responder (so we can receive key events), SwiftUI `.keyboardShortcut` without
        // modifiers stop working.
        //
        // Workaround that here by capturing things that should come from SwiftUI and send them back so that
        // the source of truth state object gets changed, and then we get informed the right way.
        case kVK_Home: viewDelegate?.shouldSendCommand(.home)
        // Tools.
        case kVK_Space: viewDelegate?.shouldSetTool(.select)
        case kVK_ANSI_V: viewDelegate?.shouldSetTool(.hand)
        case kVK_ANSI_G: viewDelegate?.shouldSetTool(.grid)
        case kVK_ANSI_R: viewDelegate?.shouldSetTool(.room)
        case kVK_ANSI_M: viewDelegate?.shouldSetTool(.measure)
        // Areas of Effect.
        case kVK_ANSI_O: viewDelegate?.shouldSetTool(.effect(.sphere))
        case kVK_ANSI_E: viewDelegate?.shouldSetTool(.effect(.emanation))
        case kVK_ANSI_Y: viewDelegate?.shouldSetTool(.effect(.cylinder))
        case kVK_ANSI_U: viewDelegate?.shouldSetTool(.effect(.cube))
        case kVK_ANSI_L: viewDelegate?.shouldSetTool(.effect(.line))
        case kVK_ANSI_I: viewDelegate?.shouldSetTool(.effect(.lineOfSight))
        case kVK_ANSI_C: viewDelegate?.shouldSetTool(.effect(.cone))
        // Responder chain.
        default: super.keyDown(with: event)
        }
    }

    override func keyUp(with event: NSEvent) {
        print("⌨️ keyUp \(event.keyCode) \(event.modifierFlags)")

        let keyCode = Int(event.keyCode)
        if let index = pressedKeys.firstIndex(of: keyCode) {
            pressedKeys.remove(at: index)
        } else {
            super.keyUp(with: event)
        }
    }

    override func flagsChanged(with event: NSEvent) {
        print("⌨️ flagsChanged \(event.modifierFlags)")

        let modifierFlags = NSEvent.ModifierFlags(
            rawValue: event.modifierFlags.rawValue
                & NSEvent.ModifierFlags.deviceIndependentFlagsMask.rawValue)

        tool?.flagsChanged(in: scene, with: event)
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        print("🖱️ Down \(event.locationInWindow)")
        tool?.mouseDown(in: scene, with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        print("🖱️ Dragged \(event.locationInWindow)")
        tool?.mouseDragged(in: scene, with: event)
    }

    override func mouseUp(with event: NSEvent) {
        print("🖱️ Up \(event.locationInWindow)")
        tool?.mouseUp(in: scene, with: event)
    }

    // MARK: Trackpad

    override func scrollWheel(with event: NSEvent) {
        guard let camera = scene.camera else { return }

        print("🖲️ scrollWheel \(event.scrollingDeltaX), \(event.scrollingDeltaY)")

        // Translate scrolling deltas (which move towards the bottom right) to the correct macOS feel for panning by
        // inverting the X delta, to get the new location for the camera.
        let delta = CGPoint(
            x: -event.scrollingDeltaX,
            y: event.scrollingDeltaY,
        )

        scene.setCamera(position: scene.convert(delta, from: camera))
    }

    override func magnify(with event: NSEvent) {
        print("🖲️ magnify \(event.magnification)")

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out, while the
        // camera uses a scale where a larger magnification is a smaller camera scale.
        scene.setCamera(scaleBy: .square(1 - event.magnification))
    }
}
