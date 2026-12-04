//
//  Dungeon+SelectionTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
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
