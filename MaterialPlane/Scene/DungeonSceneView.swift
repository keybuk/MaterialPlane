//
//  DungeonSceneView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import Carbon.HIToolbox.Events
import FifthEdition
import Metal
import OrderedCollections
import SpriteKit

final class DungeonSceneView: SKView, NSMenuItemValidation {
    override var scene: DungeonScene {
        precondition(super.scene != nil, "DungeonSceneView.scene is not set")
        return super.scene as! DungeonScene
    }

    var viewDelegate: any DungeonSceneViewDelegate?

    /// Observer for ``NSWindow.didChangeScreenNotification``
    private var didChangeScreenObserver: Any?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        registerForDraggedTypes([
            .creature,
        ])
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override func presentScene(_ scene: SKScene?) {
        #if DEBUG
        // The Metal renderer draws a particular scene.
        isMetalRendererEnabled = false
        #endif

        super.presentScene(scene)

        if scene != nil {
            didChangeScreen()
        }
    }

    override func viewDidMoveToWindow() {
        if let didChangeScreenObserver {
            NotificationCenter.default.removeObserver(didChangeScreenObserver)
            self.didChangeScreenObserver = nil
        }

        if let window {
            didChangeScreenObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didChangeScreenNotification,
                object: window,
                queue: .main,
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.didChangeScreen()
                }
            }
        }

        didChangeScreen()
    }

    func didChangeScreen() {
        // Called when window is going away or off-screen, so not an error.
        guard let screen = window?.screen,
              let displayId = screen.cgDirectDisplayID else { return }

        let physicalSizeMetric = CGDisplayScreenSize(displayId)
        guard physicalSizeMetric != .zero else { return }

        let physicalSizeImperial = CGSize(
            width: Measurement(value: physicalSizeMetric.width, unit: UnitLength.millimeters)
                .converted(to: .inches)
                .value,
            height: Measurement(value: physicalSizeMetric.height, unit: UnitLength.millimeters)
                .converted(to: .inches)
                .value,
        )

        scene.displaySize = screen.frame.size / physicalSizeImperial
    }

    // MARK: - Metal Renderer

    #if DEBUG
    /// View drawing the scene with Metal in place of this view, while enabled.
    private var metalView: DungeonMetalView?

    /// Background color of the scene before the Metal renderer was enabled.
    private var sceneBackgroundColor: NSColor?

    /// Whether the scene is drawn with Metal, by a `DungeonMetalView` covering this view.
    ///
    /// While enabled this view is paused, so it neither draws nor updates the scene, but the scene remains
    /// presented in it and it goes on receiving events.
    var isMetalRendererEnabled: Bool {
        get { metalView != nil }
        set {
            guard newValue != isMetalRendererEnabled else { return }

            if newValue {
                guard let device = MTLCreateSystemDefaultDevice() else { return }
                do {
                    let metalView = try DungeonMetalView(frame: bounds,
                                                         device: device,
                                                         scene: scene,
                                                         backgroundColor: scene.backgroundColor)
                    metalView.autoresizingMask = [.width, .height]
                    addSubview(metalView)
                    self.metalView = metalView
                } catch {
                    print("🛑 Metal renderer unavailable: \(error)")
                    return
                }

                // Pausing the view also pauses the scene, which stops SKRenderer from updating it.
                isPaused = true
                scene.isPaused = false

                // SKRenderer draws over what is already there, so the scene mustn't fill its background; and it
                // draws nothing for a scene whose scale mode is to resize to fill.
                sceneBackgroundColor = scene.backgroundColor
                scene.backgroundColor = .clear
                scene.scaleMode = .fill
            } else {
                metalView?.restoreScene()
                metalView?.removeFromSuperview()
                metalView = nil

                if let sceneBackgroundColor {
                    scene.backgroundColor = sceneBackgroundColor
                }
                scene.scaleMode = .resizeFill
                scene.size = bounds.size

                isPaused = false
            }
        }
    }
    #endif

    // MARK: - Event Handling

    var editor: Editor? {
        didSet {
            if editor?.tool != oldValue?.tool {
                print("🔨 \(editor?.tool.flatMap { String(describing: $0).capitalized } ?? "Select")")
            }
        }
    }

    override var acceptsFirstResponder: Bool {
        true
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        print("⌨️ keyDown \(event.keyCode) \(event.modifierFlags)")

        let keyCode = Int(event.keyCode)
        let keyModifierFlags = event.keyModifierFlags.subtracting([.capsLock])

        switch keyCode {
        // Escape cancels any in-progress event activity.
        case kVK_Escape where keyModifierFlags.isSubset(of: [.shift, .option, .command]):
            mouseCancelled(with: event)

        // SwiftUI doesn't take part in the AppKit responder chain, but defers to it; so once DungeonSceneView
        // becomes the first responder (so we can receive key events), SwiftUI `.keyboardShortcut` without
        // modifiers stop working.
        //
        // Workaround that here by capturing things that should come from SwiftUI and send them back so that
        // the source of truth state object gets changed, and then we get informed the right way.
        // Editing.
        case kVK_Delete where keyModifierFlags.isSubset(of: .command):
            NSApp.sendAction(#selector(NSText.delete(_:)), to: nil, from: nil)
        // Tools.
        case kVK_Space where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: nil, effect: nil)
        case kVK_ANSI_F where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: nil)
        case kVK_ANSI_M where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .measure, effect: nil)
        case kVK_ANSI_G where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .grid, effect: nil)
        case kVK_ANSI_R where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .room, effect: nil)
        // Areas of Effect.
        case kVK_ANSI_O where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: .sphere)
        case kVK_ANSI_E where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: .emanation)
        case kVK_ANSI_Y where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: .cylinder)
        case kVK_ANSI_U where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: .cube)
        case kVK_ANSI_L where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: .line)
        case kVK_ANSI_I where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: .lineOfSight)
        case kVK_ANSI_C where keyModifierFlags.isEmpty:
            viewDelegate?.setEditor(tool: .effect, effect: .cone)
        default:
            break
        }

        // Delegate to nodes that can handle key events.
        for node in scene["//*"].filter(\.acceptsFirstResponder) {
            node.keyDown(with: event)
        }

        // Delegate to the scene.
        scene.keyDown(with: event)
    }

    override func keyUp(with event: NSEvent) {
        print("⌨️ keyUp \(event.keyCode) \(event.modifierFlags)")

        // Delegate to nodes that can handle key events.
        for node in scene["//*"].filter(\.acceptsFirstResponder) {
            node.keyUp(with: event)
        }

        // Delegate to the scene.
        scene.keyUp(with: event)
    }

    override func flagsChanged(with event: NSEvent) {
        print("⌨️ flagsChanged \(event.modifierFlags)")

        // Delegate to the responder that received `mouseDown(with:)`.
        mouseResponder?.flagsChanged(with: event)

        // Delegate to nodes that can handle key events.
        for node in scene["//*"].filter(\.acceptsFirstResponder) {
            guard node != mouseResponder else { continue }
            node.flagsChanged(with: event)
        }

        // Delegate to the scene.
        if scene != mouseResponder {
            scene.flagsChanged(with: event)
        }
    }

    // MARK: Mouse

    /// Responder for mouse events.
    private var mouseResponder: NSResponder?

    override func mouseDown(with event: NSEvent) {
        print("🖱️ mouseDown \(event.locationInWindow)")

        // Find the top-most node that handles events, SKScene.nodes(at:) already filters out those that are invisible,
        // or fallback to the scene as the default responder.
        let mouseDownLocation = event.location(in: scene)
        mouseResponder = scene.nodes(at: mouseDownLocation)
            .first { $0.isUserInteractionEnabled }
            ?? scene

        mouseResponder?.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        print("🖱️ mouseDragged \(event.locationInWindow)")

        // Delegate to the responder that received `mouseDown(with:)`.
        mouseResponder?.mouseDragged(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        print("🖱️ mouseUp \(event.locationInWindow)")

        // Clear the tool that was in effect.
        if mouseResponder != nil {
            viewDelegate?.setEditor(tool: nil, effect: nil)
        }

        // Delegate to the responder that received `mouseDown(with:)` then clear.
        mouseResponder?.mouseUp(with: event)
        mouseResponder = nil
    }

    override func mouseCancelled(with event: NSEvent) {
        print("🖱️ mouseCancelled \(event.locationInWindow)")

        // When Escape is pressed outside of a mouse event, clear any tool in effect.
        if mouseResponder == nil {
            viewDelegate?.setEditor(tool: nil, effect: nil)
        }

        // Delegate to the responder that received `mouseDown(with:)` then clear.
        mouseResponder?.mouseCancelled(with: event)
        mouseResponder = nil
    }

    // MARK: Trackpad

    override func scrollWheel(with event: NSEvent) {
        print("🖲️ scrollWheel \(event.scrollingDeltaX), \(event.scrollingDeltaY)")

        // Translate scrolling deltas (which move towards the bottom right) to the correct macOS feel for panning by
        // inverting the X delta, to get the new location for the camera.
        let delta = CGPoint(
            x: -event.scrollingDeltaX,
            y: event.scrollingDeltaY,
        )

        scene.setCamera(position: scene.convert(delta, from: scene.cameraNode))
    }

    override func magnify(with event: NSEvent) {
        print("🖲️ magnify \(event.magnification)")

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out, while the
        // camera uses a scale where a larger magnification is a smaller camera scale.
        scene.setCamera(scaleBy: .square(1 - event.magnification))
    }

    // MARK: - Pasteboard

    // 📝 Because "Deselect All", "Duplicate", and "Invert Selection" are added through SwiftUI in `PasteboardCommands`,
    // they also have to be validated and implemented there.

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard scene.role == .dungeonMaster else { return false }

        return switch menuItem.action {
        case #selector(copy(_:)): fallthrough
        case #selector(cut(_:)): fallthrough
        case #selector(delete(_:)):
            !scene.dungeon.selection.isEmpty
        case #selector(paste(_:)):
            NSPasteboard.general
                .canReadItem(withDataConformingToTypes: [NSPasteboard.PasteboardType.token.rawValue])
        case #selector(NSResponder.selectAll(_:)):
            !scene.dungeon.tokens.keys
                .subtracting(scene.dungeon.selection)
                .isEmpty
        default:
            false
        }
    }

    /// Write selected set of tokens to the pasteboard.
    private func writeSelectionToPasteboard() throws {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        try pasteboard.writeObjects(
            scene.dungeon.selection.compactMap { key in
                try scene.dungeon.tokens[key]?.pasteboardItem
            },
        )
    }

    @IBAction
    func copy(_: Any) {
        guard scene.role == .dungeonMaster else { return }
        print("📋 Copy")
        do {
            try writeSelectionToPasteboard()
        } catch {
            print("Failed to write to pasteboard: \(error.localizedDescription)")
        }
    }

    @IBAction
    func cut(_: Any) {
        guard scene.role == .dungeonMaster else { return }
        print("📋 Cut")
        do {
            try writeSelectionToPasteboard()
            scene.dungeon.removeTokens(scene.dungeon.selection, actionName: "Cut")
        } catch {
            print("Failed to write to pasteboard: \(error.localizedDescription)")
        }
    }

    @IBAction
    func paste(_: Any) {
        guard scene.role == .dungeonMaster else { return }
        print("📋 Paste")
        guard let pasteboardItems = NSPasteboard.general.pasteboardItems else {
            return
        }

        do {
            let tokens = try pasteboardItems.compactMap { try $0.token }
            guard !tokens.isEmpty else { return }

            scene.dungeon.addTokens(tokens, within: scene.dungeon.camera[scene.role].frame, actionName: "Paste")
        } catch {
            print("Failed to read from pasteboard: \(error.localizedDescription)")
        }
    }

    @IBAction
    func delete(_: Any) {
        guard scene.role == .dungeonMaster else { return }
        print("📋 Delete")
        scene.dungeon.removeTokens(scene.dungeon.selection, actionName: "Delete")
    }

    override func selectAll(_: Any?) {
        guard scene.role == .dungeonMaster else { return }
        print("📋 Select All")
        scene.dungeon.select(scene.dungeon.tokens.keys)
    }

    // MARK: - Drag and Drop

    let shadowNodeName = "draggingTarget"

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        guard scene.role == .dungeonMaster else { return [] }
        print("🫳🏻 draggingEntered")

        let draggingLocation = convert(sender.draggingLocation, from: nil)
        let draggingLocationInScene = scene.convertPoint(fromView: draggingLocation)

        print("draggingLocation [view] = \(draggingLocation)")
        print("draggingLocation [scene] = \(draggingLocationInScene)")

        // When SwiftUI initiates the drag, it's from the entire CreatureRow, and it positions the image relatively
        // within that box; so if you drag from the far right of the row, the image is offset by quite a long way
        // to the left. We can't override that, the most we can do is adjust the dragging frame so at least the
        // pointer is within the bounds of the image; in the example case, on the far right of the image.
        //
        // That also means we can't position the image according to where it's going to be dropped, which matters
        // because we snap to the grid and want to show where it'll land. We can at least resize it though, and we
        // have control of our own scene, so we place a "shadow" on the map where the token will actually land.
        var dragOperation: NSDragOperation = []
        sender.enumerateDraggingItems(for: self, classes: [NSPasteboardItem.self]) { draggingItem, _, _ in
            guard let item = draggingItem.item as? NSPasteboardItem,
                  let data = item.data(forType: .creature) else { return }

            let creature: Creature
            do {
                creature = try JSONDecoder().decode(Creature.self, from: data)
            } catch {
                print("Decoding Creature from pasteboard failed: \(error.localizedDescription)")
                return
            }

            let size = self.scene.dungeon.gridSize * CGFloat(creature.gridSquares)
            let cameraSize = self.scene.convert(size, to: self.scene.cameraNode)

            print("size [scene] = \(size)")
            print("size [view] = \(cameraSize)")

            // Use camera size so the dragging image reflects the scale factor.
            print("draggingFrame = \(draggingItem.draggingFrame)")
            draggingItem.setDraggingFrame(
                CGRect(origin: draggingLocation, size: cameraSize),
                contents: creature.tokenImage,
            )
            print("draggingFrame ← \(draggingItem.draggingFrame)")

            // Make a shadow by using the token as the mask of a crop node.
            let texture = SKTexture(image: creature.tokenImage)
            let shadowNode = ShadowNode(texture: texture, size: size)
            shadowNode.name = self.shadowNodeName
            shadowNode.position = draggingLocationInScene
            shadowNode.zPosition = DungeonScene.ZPosition.tokens.rawValue
            self.scene.addChild(shadowNode)

            // We can accept this drag.
            dragOperation = .generic
        }

        return dragOperation
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        guard scene.role == .dungeonMaster else { return [] }
        print("🫳🏻 draggingUpdated")

        print("draggingLocation [view] = \(sender.draggingLocation)")

        // As discussed above, thanks to SwiftUI, the image is offset from draggingLocation (the mouse cursor).
        // Since we want the image to drop where it seems to be, we need to get its actual dragging frame.
        sender.enumerateDraggingItems(for: self, classes: [NSPasteboardItem.self]) { draggingItem, _, _ in
            print("draggingFrame [view] = \(draggingItem.draggingFrame)")

            if let shadowNode = self.scene.childNode(withName: self.shadowNodeName) as? ShadowNode {
                if NSEvent.modifierFlags.contains(.option) {
                    shadowNode.position = self.scene.convertPoint(fromView: draggingItem.draggingFrame.mid)
                } else {
                    shadowNode.position = CGRect(
                        origin: self.scene.convertPoint(fromView: draggingItem.draggingFrame.mid),
                        bounds: shadowNode.size,
                    )
                    .snapTo(self.scene.dungeon.gridSize)
                }
                print("position ← \(shadowNode.position)")
            }
        }

        return .generic
    }

    override func draggingExited(_: any NSDraggingInfo?) {
        guard scene.role == .dungeonMaster else { return }
        print("🫳🏻 draggingExited")

        if let node = scene.childNode(withName: shadowNodeName) {
            node.removeFromParent()
        }
    }

    override func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        guard scene.role == .dungeonMaster else { return false }
        print("🫳🏻 prepareForDragOperation")

        // Animate the image falling onto its shadow.
        sender.animatesToDestination = true
        return true
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        guard scene.role == .dungeonMaster else { return false }
        print("🫳🏻 performDragOperation")

        print("draggingLocation [view] = \(sender.draggingLocation)")

        // Because we set animatesToDestination to true in prepareForDragOperation, setting the dragging frame
        // here actually does animate the image going to it. So we can have it fall onto its snapped to grid
        // shadow.
        var dropped = false
        sender.enumerateDraggingItems(for: self, classes: [NSPasteboardItem.self]) { draggingItem, _, _ in
            guard let item = draggingItem.item as? NSPasteboardItem,
                  let data = item.data(forType: .creature) else { return }

            let creature: Creature
            do {
                creature = try JSONDecoder().decode(Creature.self, from: data)
            } catch {
                print("Decoding Creature from pasteboard failed: \(error.localizedDescription)")
                return
            }

            print("draggingFrame [view] = \(draggingItem.draggingFrame)")

            let dropPosition = if NSEvent.modifierFlags.contains(.option) {
                self.scene.convertPoint(fromView: draggingItem.draggingFrame.mid)
            } else {
                CGRect(origin: self.scene.convertPoint(fromView: draggingItem.draggingFrame.mid),
                       bounds: self.scene.dungeon.gridSize * CGFloat(creature.gridSquares))
                    .snapTo(self.scene.dungeon.gridSize)
            }
            print("dropPosition ← \(dropPosition)")

            draggingItem.setDraggingFrame(
                CGRect(origin: self.scene.convertPoint(toView: dropPosition),
                       bounds: draggingItem.draggingFrame.size),
                contents: draggingItem.imageComponents?.first?.contents,
            )
            print("draggingFrame [view] ← \(draggingItem.draggingFrame)")

            self.scene.dungeon.addToken(forCreature: creature, at: dropPosition)
            dropped = true
        }

        return dropped
    }

    override func concludeDragOperation(_: any NSDraggingInfo?) {
        guard scene.role == .dungeonMaster else { return }
        print("🫳🏻 concludeDragOperation")

        if let node = scene.childNode(withName: shadowNodeName) {
            node.removeFromParent()
        }
    }
}
