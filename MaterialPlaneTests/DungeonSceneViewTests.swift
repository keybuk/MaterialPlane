//
//  DungeonSceneViewTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/24/26.
//

import Carbon.HIToolbox.Events
import SpriteKit
import Testing
@testable import MaterialPlane

private final class TestNode: SKSpriteNode {
    private var acceptsKeyboardEvents: Bool
    private var acceptsMouseEvents: Bool

    var events: [(String, NSEvent)] = []

    init(acceptsKeyboardEvents: Bool = true, acceptsMouseEvents: Bool = true) {
        self.acceptsKeyboardEvents = acceptsKeyboardEvents
        self.acceptsMouseEvents = acceptsMouseEvents
        super.init(texture: nil, color: .white, size: .square(50))
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool {
        get { acceptsKeyboardEvents }
        set {}
    }

    override var isUserInteractionEnabled: Bool {
        get { acceptsMouseEvents }
        set {}
    }

    override func keyDown(with event: NSEvent) {
        events.append(("keyDown", event))
    }

    override func keyUp(with event: NSEvent) {
        events.append(("keyUp", event))
    }

    override func flagsChanged(with event: NSEvent) {
        events.append(("flagsChanged", event))
    }

    override func mouseDown(with event: NSEvent) {
        events.append(("mouseDown", event))
    }

    override func mouseDragged(with event: NSEvent) {
        events.append(("mouseDragged", event))
    }

    override func mouseUp(with event: NSEvent) {
        events.append(("mouseUp", event))
    }

    override func mouseCancelled(with event: NSEvent) {
        events.append(("mouseCancelled", event))
    }
}

private class TestDelegate: DungeonSceneViewDelegate {
    var tool: Editor.Tool?
    var effect: Effect?

    func setEditor(tool: MaterialPlane.Editor.Tool?, effect: MaterialPlane.Effect?) {
        self.tool = tool
        self.effect = effect
    }
}

private final class TestApplicationDelegate: NSObject, NSApplicationDelegate {
    var deleteCalled = false

    @IBAction
    func delete(_: Any) {
        deleteCalled = true
    }
}

@MainActor
struct DungeonSceneViewKeyDownTests {
    static let toolShortcuts: [(Int, String, Editor.Tool?)] = [
        (kVK_Space, " ", nil),
        (kVK_ANSI_F, "F", .effect),
        (kVK_ANSI_M, "M", .measure),
        (kVK_ANSI_G, "G", .grid),
        (kVK_ANSI_R, "R", .room),
    ]

    static let effectShortcuts: [(Int, String, Effect?)] = [
        (kVK_ANSI_O, "O", .sphere),
        (kVK_ANSI_E, "E", .emanation),
        (kVK_ANSI_Y, "Y", .cylinder),
        (kVK_ANSI_U, "U", .cube),
        (kVK_ANSI_L, "L", .line),
        (kVK_ANSI_I, "I", .lineOfSight),
        (kVK_ANSI_C, "C", .cone),
    ]

    @Test(arguments: await toolShortcuts)
    func `keyDown(with:) implements shortcuts for tools`(keyCode: Int, keys: String, tool: Editor.Tool?) throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let delegate = TestDelegate()
        view.viewDelegate = delegate

        // Test without modifier.
        try window.keyDownEvent(keyCode: keyCode, characters: keys)
        #expect(delegate.tool == tool)

        // Test again with modifier, which should be ignored.
        delegate.tool = nil
        try window.keyDownEvent(keyCode: keyCode, characters: keys, modifierFlags: [.shift])
        #expect(delegate.tool == nil)
    }

    @Test(arguments: await effectShortcuts)
    func `keyDown(with:) implements shortcuts for effects`(keyCode: Int, keys: String, effect: Effect?) throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let delegate = TestDelegate()
        view.viewDelegate = delegate

        // Test without modifier.
        try window.keyDownEvent(keyCode: keyCode, characters: keys)
        #expect(delegate.effect == effect)

        // Test again with modifier, which should be ignored.
        delegate.effect = nil
        try window.keyDownEvent(keyCode: keyCode, characters: keys, modifierFlags: [.shift])
        #expect(delegate.effect == nil)
    }

    @Test
    func `keyDown(with:) implements delete shortcut`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // The Library window opens when the Library is empty, and as the key window would take the action.
        NSApp.keyWindow?.close()

        let delegate = TestApplicationDelegate()
        NSApp.delegate = delegate

        // Test without modifier.
        try window.keyDownEvent(keyCode: kVK_Delete)
        #expect(delegate.deleteCalled == true)

        // Test with modifier.
        delegate.deleteCalled = false
        try window.keyDownEvent(keyCode: kVK_Delete, modifierFlags: [.command])
        #expect(delegate.deleteCalled == true)

        // Test with wrong modifier.
        delegate.deleteCalled = false
        try window.keyDownEvent(keyCode: kVK_Delete, modifierFlags: [.command, .shift])
        #expect(delegate.deleteCalled == false)
    }
}

@MainActor
struct DungeonSceneViewKeyEventTests {
    @Test
    func `keyDown(with:) delegates event to acceptsFirstResponder nodes`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node1 = TestNode()
        scene.addChild(node1)

        let node2 = TestNode(acceptsKeyboardEvents: false)
        scene.addChild(node2)

        let node3 = TestNode()
        scene.addChild(node3)

        let event = try window.keyDownEvent(keyCode: kVK_Space, characters: " ")

        #expect(node1.events.count == 1)
        #expect(node1.events[0] == ("keyDown", event))

        #expect(node2.events.isEmpty)

        #expect(node3.events.count == 1)
        #expect(node3.events[0] == ("keyDown", event))
    }

    @Test
    func `keyUp(with:) delegates event to acceptsFirstResponder nodes`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node1 = TestNode()
        scene.addChild(node1)

        let node2 = TestNode(acceptsKeyboardEvents: false)
        scene.addChild(node2)

        let node3 = TestNode()
        scene.addChild(node3)

        let event = try window.keyUpEvent(keyCode: kVK_Space, characters: " ")

        #expect(node1.events.count == 1)
        #expect(node1.events[0] == ("keyUp", event))

        #expect(node2.events.isEmpty)

        #expect(node3.events.count == 1)
        #expect(node3.events[0] == ("keyUp", event))
    }

    @Test
    func `flagsChanged(with:) delegates event to acceptsFirstResponder nodes`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node1 = TestNode()
        scene.addChild(node1)

        let node2 = TestNode(acceptsKeyboardEvents: false)
        scene.addChild(node2)

        let node3 = TestNode()
        scene.addChild(node3)

        let event = try window.flagsChangedEvent(modifierFlags: [.shift])

        #expect(node1.events.count == 1)
        #expect(node1.events[0] == ("flagsChanged", event))

        #expect(node2.events.isEmpty)

        #expect(node3.events.count == 1)
        #expect(node3.events[0] == ("flagsChanged", event))
    }
}

@MainActor
struct DungeonSceneViewMouseEventTests {
    @Test
    func `mouseDown(with:) delegates event to correct node`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // First node is in correct position but has 0 alpha.
        let node1 = TestNode()
        node1.position = CGPoint(x: 100, y: 100)
        node1.alpha = 0
        scene.addChild(node1)

        // Second node is in correct position but is hidden.
        let node2 = TestNode()
        node2.position = CGPoint(x: 100, y: 100)
        node2.isHidden = true
        scene.addChild(node2)

        // Third node is in correct position but doesn't accept mouse events.
        let node3 = TestNode(acceptsMouseEvents: false)
        node3.position = CGPoint(x: 100, y: 100)
        scene.addChild(node3)

        // Fourth node is in wrong position.
        let node4 = TestNode()
        node4.position = CGPoint(x: -100, y: 100)
        scene.addChild(node4)

        // Fifth node should not get the event because it'll be under the next node.
        let node5 = TestNode()
        node5.position = CGPoint(x: 100, y: 100)
        scene.addChild(node5)

        // Sixth node is on top, so should get the event.
        let node6 = TestNode()
        node6.position = CGPoint(x: 100, y: 100)
        scene.addChild(node6)

        let event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node1.events.isEmpty)
        #expect(node2.events.isEmpty)
        #expect(node3.events.isEmpty)
        #expect(node4.events.isEmpty)
        #expect(node5.events.isEmpty)

        #expect(node6.events.count == 1)
        #expect(node6.events[0] == ("mouseDown", event))
    }

    @Test
    func `mouseDragged(with:) delegates event to node that received mouseDown(with:)`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        var event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 1)
        #expect(try #require(node.events.last) == ("mouseDown", event))

        event = try window.mouseDraggedEvent(at: CGPoint(x: 110, y: 110))

        #expect(node.events.count == 2)
        #expect(try #require(node.events.last) == ("mouseDragged", event))
    }

    @Test
    func `mouseDragged(with:) discards event if mouseDown(with:) missed the node`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        try window.mouseDownEvent(at: CGPoint(x: 0, y: 0))

        #expect(node.events.isEmpty)

        try window.mouseDraggedEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.isEmpty)
    }

    @Test
    func `mouseUp(with:) delegates event to node that received mouseDown(with:)`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        var event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 1)
        #expect(try #require(node.events.last) == ("mouseDown", event))

        event = try window.mouseUpEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 2)
        #expect(try #require(node.events.last) == ("mouseUp", event))
    }

    @Test
    func `mouseUp(with:) prevents further mouse events to the node`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        var event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 1)
        #expect(try #require(node.events.last) == ("mouseDown", event))

        event = try window.mouseUpEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 2)
        #expect(try #require(node.events.last) == ("mouseUp", event))

        event = try window.mouseDraggedEvent(at: CGPoint(x: 110, y: 110))

        #expect(node.events.count == 2)
    }

    @Test
    func `mouseUp(with:) clears the active tool`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let delegate = TestDelegate()
        view.viewDelegate = delegate

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        delegate.tool = .grid

        try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))
        try window.mouseUpEvent(at: CGPoint(x: 100, y: 100))

        #expect(delegate.tool == nil)
    }

    @Test
    func `mouseUp(with:) discards event if mouseDown(with:) missed the node`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        try window.mouseDownEvent(at: CGPoint(x: 0, y: 0))

        #expect(node.events.isEmpty)

        try window.mouseUpEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.isEmpty)
    }

    @Test
    func `mouseCancelled(with:) delegates event to node that received mouseDown(with:)`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        var event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 1)
        #expect(try #require(node.events.last) == ("mouseDown", event))

        event = try window.mouseCancelledEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 2)
        #expect(try #require(node.events.last) == ("mouseCancelled", event))
    }

    @Test
    func `mouseCancelled(with:) cancels further mouse events to the node`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        var event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 1)
        #expect(try #require(node.events.last) == ("mouseDown", event))

        event = try window.mouseCancelledEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 2)
        #expect(try #require(node.events.last) == ("mouseCancelled", event))

        event = try window.mouseDraggedEvent(at: CGPoint(x: 110, y: 110))

        #expect(node.events.count == 2)
    }

    @Test
    func `mouseCancelled(with:) retains the active tool`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let delegate = TestDelegate()
        view.viewDelegate = delegate

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        delegate.tool = .grid

        try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))
        try window.mouseCancelledEvent(at: CGPoint(x: 100, y: 100))

        #expect(delegate.tool == .grid)
    }

    @Test
    func `mouseCancelled(with:) clears the active tool outside of a mouse event`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let delegate = TestDelegate()
        view.viewDelegate = delegate

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        delegate.tool = .grid

        try window.mouseCancelledEvent()

        #expect(delegate.tool == nil)
    }

    @Test
    func `mouseCancelled(with:) discards event if mouseDown(with:) missed the node`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode()
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        try window.mouseDownEvent(at: CGPoint(x: 0, y: 0))

        #expect(node.events.isEmpty)

        try window.mouseCancelledEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.isEmpty)
    }

    @Test
    func `flagsChanged(with:) delegates event to node that received mouseDown(with:)`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode(acceptsKeyboardEvents: false)
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        var event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 1)
        #expect(try #require(node.events.last) == ("mouseDown", event))

        event = try window.flagsChangedEvent(at: CGPoint(x: 100, y: 100), modifierFlags: [.shift])

        #expect(node.events.count == 2)
        #expect(try #require(node.events.last) == ("flagsChanged", event))
    }

    @Test
    func `flagsChangedWith(with:) discards event if mouseDown(with:) missed the node`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode(acceptsKeyboardEvents: false)
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        try window.mouseDownEvent(at: CGPoint(x: 0, y: 0))

        #expect(node.events.isEmpty)

        try window.flagsChangedEvent(at: CGPoint(x: 0, y: 0), modifierFlags: [.shift])

        #expect(node.events.isEmpty)
    }

    @Test
    func `keyDown(with:) sends mouseCancelled(with:) to node that received mouseDown(with:)`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let node = TestNode(acceptsKeyboardEvents: false)
        node.position = CGPoint(x: 100, y: 100)
        scene.addChild(node)

        var event = try window.mouseDownEvent(at: CGPoint(x: 100, y: 100))

        #expect(node.events.count == 1)
        #expect(try #require(node.events.last) == ("mouseDown", event))

        event = try window.keyDownEvent(keyCode: kVK_Escape)

        #expect(node.events.count == 2)
        #expect(try #require(node.events.last) == ("mouseCancelled", event))
    }
}
