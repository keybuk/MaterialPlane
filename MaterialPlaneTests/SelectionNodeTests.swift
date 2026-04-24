//
//  SelectionNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/24/26.
//

import Carbon.HIToolbox.Events
import FifthEdition
import OrderedCollections
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct SelectionNodeKeyEventTests {
    static let movementShortcuts: [(Int, CGFloat, CGFloat)] = [
        (kVK_UpArrow, 0, 1),
        (kVK_LeftArrow, -1, 0),
        (kVK_DownArrow, 0, -1),
        (kVK_RightArrow, 1, 0),
    ]

    @Test
    func `acceptsFirstResponder returns true`() {
        let selectionNode = SelectionNode()
        #expect(selectionNode.acceptsFirstResponder)
    }

    @Test(arguments: await movementShortcuts)
    func `keyDown(with:) moves selection when arrow keys pressed`(keyCode: Int, dx: CGFloat, dy: CGFloat) throws {
        let dungeon = Dungeon()

        var expectedPosition = CGPoint(x: 100, y: 100)
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        let key = dungeon.addToken(forCreature: creature, at: expectedPosition)

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Event with correct modifiers should be handled.
        try window.keyDownEvent(keyCode: keyCode, modifierFlags: [.function, .numericPad])

        expectedPosition = CGPoint(x: expectedPosition.x + dungeon.gridSize.width * dx,
                                   y: expectedPosition.y + dungeon.gridSize.height * dy)
        #expect(dungeon.tokens[key]?.position == expectedPosition)

        // Event without any modifiers should be handled too.
        try window.keyDownEvent(keyCode: keyCode, modifierFlags: [])

        expectedPosition = CGPoint(x: expectedPosition.x + dungeon.gridSize.width * dx,
                                   y: expectedPosition.y + dungeon.gridSize.height * dy)
        #expect(dungeon.tokens[key]?.position == expectedPosition)

        // Event with additional modifiers should not be handled.
        try window.keyDownEvent(keyCode: keyCode, modifierFlags: [.function, .numericPad, .command])

        #expect(dungeon.tokens[key]?.position == expectedPosition)
    }
}
