//
//  DungeonSceneView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import Carbon.HIToolbox.Events
import FifthEdition
import OrderedCollections
import SpriteKit

class DungeonSceneView: SKView, NSMenuItemValidation {
    override var scene: DungeonScene {
        precondition(super.scene != nil, "DungeonSceneView.scene is not set")
        return super.scene as! DungeonScene
    }

    var viewDelegate: (any DungeonSceneViewDelegate)?

    /// Default responder for events.
    private var defaultResponder: NSResponder?

    /// Observer for ``NSWindow.didChangeScreenNotification``
    private var didChangeScreenObserver: Any?

    /// Set of pressed leys that are panning the camera.
    private var pressedKeys: Set<Int> = []

    /// Camera panning movement per frame.
    private let keyboardPanningSpeed: CGFloat = 10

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
        let changingScene = super.scene != nil
        if changingScene {
            defaultResponder = nil
        }

        super.presentScene(scene)

        if changingScene {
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

    // MARK: - Event Handling

    override var acceptsFirstResponder: Bool {
        true
    }

    /// Set the view editing settings.
    /// - Parameter editor: Editor settings.
    func setEditor(_ editor: Editor) {
        let currentTool: Editor.Tool? = switch defaultResponder {
        case is SelectTool: .select
        case is HandTool: .hand
        case is GridTool: .grid
        default: nil
        }
        guard editor.tool != currentTool else { return }
        print("🔨 \(editor.tool)")

        defaultResponder?.mouseCancelled(with: NSEvent())

        defaultResponder = switch editor.tool {
        case .select: SelectTool(scene: scene)
        case .hand: HandTool(scene: scene)
        case .grid: GridTool(scene: scene)
        default: nil
        }
    }

    func update(_: TimeInterval) {
        if !pressedKeys.isEmpty {
            // Use WASD to pan the camera, by calculating the delta of movement and translating from camera coordinates
            // to scene coordinates to get the new location of the camera.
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

            scene.setCamera(position: scene.convert(delta, from: scene.cameraNode))
        }
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        print("⌨️ keyDown \(event.keyCode) \(event.modifierFlags)")

        let keyCode = Int(event.keyCode)
        let keyModifierFlags = event.keyModifierFlags.subtracting([.capsLock])

        switch keyCode {
        // Use WASD to pan the camera.
        case kVK_ANSI_W where keyModifierFlags.isEmpty: fallthrough
        case kVK_ANSI_A where keyModifierFlags.isEmpty: fallthrough
        case kVK_ANSI_S where keyModifierFlags.isEmpty: fallthrough
        case kVK_ANSI_D where keyModifierFlags.isEmpty:
            pressedKeys.insert(keyCode)
        // Escape cancels any in-progress event activity.
        case kVK_Escape where keyModifierFlags.isSubset(of: [.option, .command]):
            mouseCancelled(with: event)
        // Home sets the scene camera.
        case kVK_Home where keyModifierFlags.isSubset(of: .function):
            scene.setCamera(position: .zero)

        // SwiftUI doesn't take part in the AppKit responder chain, but defers to it; so once DungeonSceneView
        // becomes the first responder (so we can receive key events), SwiftUI `.keyboardShortcut` without
        // modifiers stop working.
        //
        // Workaround that here by capturing things that should come from SwiftUI and send them back so that
        // the source of truth state object gets changed, and then we get informed the right way.
        // Editing.
        case kVK_Delete where keyModifierFlags.isSubset(of: .command) && scene.role == .dungeonMaster:
            NSApp.sendAction(#selector(NSText.delete(_:)), to: nil, from: nil)
        // Tools.
        case kVK_Space where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .select, effect: nil)
        case kVK_ANSI_V where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .hand, effect: nil)
        case kVK_ANSI_F where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: nil)
        case kVK_ANSI_M where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .measure, effect: nil)
        case kVK_ANSI_G where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .grid, effect: nil)
        case kVK_ANSI_R where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .room, effect: nil)
        // Areas of Effect.
        case kVK_ANSI_O where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: .sphere)
        case kVK_ANSI_E where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: .emanation)
        case kVK_ANSI_Y where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: .cylinder)
        case kVK_ANSI_U where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: .cube)
        case kVK_ANSI_L where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: .line)
        case kVK_ANSI_I where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: .lineOfSight)
        case kVK_ANSI_C where keyModifierFlags.isEmpty && scene.role == .dungeonMaster:
            viewDelegate?.setEditor(tool: .effect, effect: .cone)
        // Call the default responder to handle the key.
        default:
            defaultResponder?.keyDown(with: event)
        }
    }

    override func keyUp(with event: NSEvent) {
        print("⌨️ keyUp \(event.keyCode) \(event.modifierFlags)")

        let keyCode = Int(event.keyCode)

        if pressedKeys.remove(keyCode) == nil {
            defaultResponder?.keyUp(with: event)
        }
    }

    override func flagsChanged(with event: NSEvent) {
        print("⌨️ flagsChanged \(event.modifierFlags)")

        // If modifier keys get pressed, stop WASD panning so we don't get stuck.
        if event.keyModifierFlags.isSubset(of: [.capsLock]) {
            pressedKeys.removeAll()
        }

        defaultResponder?.flagsChanged(with: event)
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        print("🖱️ mouseDown \(event.locationInWindow)")

        defaultResponder?.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        print("🖱️ mouseDragged \(event.locationInWindow)")

        defaultResponder?.mouseDragged(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        print("🖱️ mouseUp \(event.locationInWindow)")

        defaultResponder?.mouseUp(with: event)
    }

    override func mouseCancelled(with event: NSEvent) {
        print("🖱️ mouseCancelled \(event.locationInWindow)")

        defaultResponder?.mouseCancelled(with: event)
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

    override func draggingExited(_: (any NSDraggingInfo)?) {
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

    override func concludeDragOperation(_: (any NSDraggingInfo)?) {
        guard scene.role == .dungeonMaster else { return }
        print("🫳🏻 concludeDragOperation")

        if let node = scene.childNode(withName: shadowNodeName) {
            node.removeFromParent()
        }
    }
}
