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

private final class TestNode: SKNode {
    private var acceptsKeyboardEvents: Bool

    var events: [NSEvent] = []

    init(acceptsKeyboardEvents: Bool = true) {
        self.acceptsKeyboardEvents = acceptsKeyboardEvents
        super.init()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool {
        get { acceptsKeyboardEvents }
        set {}
    }

    override func keyDown(with event: NSEvent) {
        events.append(event)
    }

    override func keyUp(with event: NSEvent) {
        events.append(event)
    }

    override func flagsChanged(with event: NSEvent) {
        events.append(event)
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
        #expect(node1.events[0] == event)

        #expect(node2.events.isEmpty)

        #expect(node3.events.count == 1)
        #expect(node3.events[0] == event)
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
        #expect(node1.events[0] == event)

        #expect(node2.events.isEmpty)

        #expect(node3.events.count == 1)
        #expect(node3.events[0] == event)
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
        #expect(node1.events[0] == event)

        #expect(node2.events.isEmpty)

        #expect(node3.events.count == 1)
        #expect(node3.events[0] == event)
    }
}

@MainActor
struct DungeonSceneViewKeyDownTests {
    static let toolShortcuts: [(Int, String, Editor.Tool?)] = [
        (kVK_Space, " ", .select),
        (kVK_ANSI_V, "V", .hand),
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
