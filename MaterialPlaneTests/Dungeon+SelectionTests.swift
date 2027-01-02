//
//  Dungeon+SelectionTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import FifthEdition
import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonSelectTests {
    @Test
    func `select(_:) sets selection`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
        ])

        dungeon.select([keys[0]])
        #expect(dungeon.selection == [keys[0]])
    }

    @Test
    func `select(_:) does nothing when selection is unchanged`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 100, y: 100)),
            ])
        }

        dungeon.select([keys[0]])
        #expect(!undoManager.canUndo)
    }

    @Test
    func `select(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 100, y: 100)),
                Token(position: CGPoint(x: 200, y: 200)),
            ])
        }

        dungeon.select([keys[0]])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Selection")
    }

    @Test
    func `select(_:) undo restores previous selection`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 100, y: 100)),
                Token(position: CGPoint(x: 200, y: 200)),
            ])
        }

        dungeon.select([keys[0]])
        undoManager.undo()
        #expect(dungeon.selection == keys)
    }

    @Test
    func `select(_:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 100, y: 100)),
                Token(position: CGPoint(x: 200, y: 200)),
            ])
        }

        dungeon.select([keys[0]])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Selection")
    }

    @Test
    func `select(_:) redo restores new selection`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 100, y: 100)),
                Token(position: CGPoint(x: 200, y: 200)),
            ])
        }

        dungeon.select([keys[0]])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.selection == [keys[0]])
    }
}

@MainActor
struct DungeonSelectedCreaturesTests {
    @Test
    func `selectedCreatures is the creatures of the selected tokens, sorted by name`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(creature: Creature.preview("Goblin Bailiff", source: "XMF")),
            Token(creature: Creature.preview("Adult Red Tape Dragon", source: "XMF")),
            Token(creature: Creature.preview("Adult Red Tape Dragon", source: "MF")),
        ])

        dungeon.select([keys[0], keys[1]])
        #expect(dungeon.selectedCreatures == [
            Creature.preview("Adult Red Tape Dragon", source: "XMF"),
            Creature.preview("Goblin Bailiff", source: "XMF"),
        ])
    }

    @Test
    func `selectedCreatures lists each creature once`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(creature: Creature.preview("Goblin Bailiff", source: "XMF")),
            Token(creature: Creature.preview("Goblin Bailiff", source: "XMF")),
        ])

        dungeon.select(keys)
        #expect(dungeon.selectedCreatures == [Creature.preview("Goblin Bailiff", source: "XMF")])
    }

    @Test
    func `selectedCreatures skips tokens without a creature`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(),
            Token(creature: Creature.preview("Goblin Bailiff", source: "XMF")),
        ])

        dungeon.select(keys)
        #expect(dungeon.selectedCreatures == [Creature.preview("Goblin Bailiff", source: "XMF")])
    }
}
