//
//  Dungeon+EncounterTests.swift
//  MaterialPlaneTests
//

import CoreGraphics
import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonEncounterOrderTests {
    @Test
    func `encounterOrder is token order when initiativeOrder is empty`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(), Token(), Token()])

        #expect(dungeon.encounterOrder == keys)
    }

    @Test
    func `encounterOrder puts initiativeOrder first and appends other tokens`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(), Token(), Token()])
        dungeon.initiativeOrder = [keys[2], keys[0]]

        #expect(dungeon.encounterOrder == [keys[2], keys[0], keys[1]])
    }

    @Test
    func `encounterOrder skips removed tokens`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(), Token(), Token()])
        dungeon.initiativeOrder = [keys[2], keys[1], keys[0]]
        dungeon.removeTokens([keys[1]])

        #expect(dungeon.encounterOrder == [keys[2], keys[0]])
        #expect(dungeon.initiativeOrder == [keys[2], keys[1], keys[0]])
    }

    @Test
    func `undo of remove restores token to its place in the encounter`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token(), Token(), Token()])
        }
        dungeon.initiativeOrder = [keys[2], keys[1], keys[0]]

        dungeon.removeTokens([keys[1]])
        undoManager.undo()

        #expect(dungeon.encounterOrder == [keys[2], keys[1], keys[0]])
    }

    @Test
    func `state saves encounterOrder without removed tokens`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(), Token(), Token()])
        dungeon.initiativeOrder = [keys[2], keys[1]]
        dungeon.removeTokens([keys[1]])

        #expect(dungeon.state.initiativeOrder == [keys[2], keys[0]])
    }
}

@MainActor
struct DungeonOutOfOrderInitiativesTests {
    @Test
    func `empty when in initiative order`() {
        let dungeon = Dungeon()
        dungeon.addTokens([
            Token(initiative: 20),
            Token(initiative: 15),
            Token(initiative: 15),
            Token(initiative: 3),
        ])

        #expect(dungeon.outOfOrderInitiatives.isEmpty)
    }

    @Test
    func `contains both tokens where initiative increases`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(initiative: 20),
            Token(initiative: 5),
            Token(initiative: 15),
        ])

        #expect(dungeon.outOfOrderInitiatives == [keys[1], keys[2]])
    }

    @Test
    func `skips tokens without initiative`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(initiative: 5),
            Token(),
            Token(initiative: 15),
        ])

        #expect(dungeon.outOfOrderInitiatives == [keys[0], keys[2]])
    }
}

@MainActor
struct DungeonMoveInitiativeOrderTests {
    @Test
    func `moveInitiativeOrder(fromOffsets:toOffset:) moves tokens`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(), Token(), Token()])

        dungeon.moveInitiativeOrder(fromOffsets: [2], toOffset: 0)

        #expect(dungeon.encounterOrder == [keys[2], keys[0], keys[1]])
    }

    @Test
    func `moveInitiativeOrder(fromOffsets:toOffset:) does not change initiative`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(initiative: 20), Token(initiative: 10)])

        dungeon.moveInitiativeOrder(fromOffsets: [1], toOffset: 0)

        #expect(dungeon.encounterOrder == [keys[1], keys[0]])
        #expect(dungeon.tokens[keys[0]]?.initiative == 20)
        #expect(dungeon.tokens[keys[1]]?.initiative == 10)
    }

    @Test
    func `moveInitiativeOrder(fromOffsets:toOffset:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token(), Token(), Token()])
        }

        dungeon.moveInitiativeOrder(fromOffsets: [2], toOffset: 0)
        #expect(undoManager.undoActionName == "Reorder Encounter")

        undoManager.undo()
        #expect(dungeon.encounterOrder == keys)
    }
}

@MainActor
struct DungeonSetInitiativeTests {
    @Test
    func `setInitiative(_:forKey:) sets initiative`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token()])

        dungeon.setInitiative(12, forKey: keys[0])

        #expect(dungeon.tokens[keys[0]]?.initiative == 12)
    }

    @Test
    func `setInitiative(_:forKey:) sorts token above lower initiatives`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(initiative: 20),
            Token(initiative: 10),
            Token(initiative: 5),
            Token(),
        ])
        dungeon.initiativeOrder = [keys[0], keys[1], keys[2], keys[3]]

        dungeon.setInitiative(15, forKey: keys[3])

        #expect(dungeon.encounterOrder == [keys[0], keys[3], keys[1], keys[2]])
    }

    @Test
    func `setInitiative(_:forKey:) sorts token below equal initiatives`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(initiative: 10),
            Token(initiative: 10),
            Token(),
        ])

        dungeon.setInitiative(10, forKey: keys[2])

        #expect(dungeon.encounterOrder == [keys[0], keys[1], keys[2]])
    }

    @Test
    func `setInitiative(_:forKey:) sorts token above tokens without initiative`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(initiative: 10),
            Token(),
            Token(),
        ])

        dungeon.setInitiative(3, forKey: keys[2])

        #expect(dungeon.encounterOrder == [keys[0], keys[2], keys[1]])
    }

    @Test
    func `setInitiative(_:forKey:) leaves other tokens out of order`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(initiative: 5),
            Token(initiative: 20),
            Token(),
        ])

        dungeon.setInitiative(10, forKey: keys[2])

        #expect(dungeon.encounterOrder == [keys[2], keys[0], keys[1]])
    }

    @Test
    func `setInitiative(_:forKey:) with nil leaves token in place`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(initiative: 20),
            Token(initiative: 10),
            Token(initiative: 5),
        ])

        dungeon.setInitiative(nil, forKey: keys[1])

        #expect(dungeon.tokens[keys[1]]?.initiative == nil)
        #expect(dungeon.encounterOrder == keys)
    }

    @Test
    func `setInitiative(_:forKey:) returns nil for missing token`() {
        let dungeon = Dungeon()

        #expect(dungeon.setInitiative(10, forKey: Dungeon.Key()) == nil)
    }

    @Test
    func `setInitiative(_:forKey:) undo restores initiative and order`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token(initiative: 10), Token()])
        }

        dungeon.setInitiative(15, forKey: keys[1])
        #expect(undoManager.undoActionName == "Initiative")

        undoManager.undo()
        #expect(dungeon.tokens[keys[1]]?.initiative == nil)
        #expect(dungeon.encounterOrder == keys)

        undoManager.redo()
        #expect(dungeon.tokens[keys[1]]?.initiative == 15)
        #expect(dungeon.encounterOrder == [keys[1], keys[0]])
    }
}

@MainActor
struct DungeonHitPointsTests {
    @Test
    func `damage(_:forKey:) reduces hit points`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(hitPoints: Token.HitPoints(maximum: 20))])

        dungeon.damage(7, forKey: keys[0])

        #expect(dungeon.tokens[keys[0]]?.hitPoints == Token.HitPoints(current: 13, maximum: 20))
    }

    @Test
    func `damage(_:forKey:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token(hitPoints: Token.HitPoints(maximum: 20))])
        }

        dungeon.damage(7, forKey: keys[0])
        #expect(undoManager.undoActionName == "Damage")

        undoManager.undo()
        #expect(dungeon.tokens[keys[0]]?.hitPoints == Token.HitPoints(maximum: 20))
    }

    @Test
    func `damage(_:forKey:) does nothing without hit points`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }

        dungeon.damage(7, forKey: keys[0])
        #expect(dungeon.tokens[keys[0]]?.hitPoints == nil)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `heal(_:forKey:) increases hit points`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token(hitPoints: Token.HitPoints(current: 5, maximum: 20))])
        }

        dungeon.heal(4, forKey: keys[0])
        #expect(dungeon.tokens[keys[0]]?.hitPoints == Token.HitPoints(current: 9, maximum: 20))
        #expect(undoManager.undoActionName == "Heal")
    }

    @Test
    func `setHitPointMaximum(_:forKey:) starts tracking hit points`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token()])

        dungeon.setHitPointMaximum(30, forKey: keys[0])

        #expect(dungeon.tokens[keys[0]]?.hitPoints == Token.HitPoints(current: 30, maximum: 30))
    }

    @Test
    func `setHitPointMaximum(_:forKey:) changes current hit points by the same amount`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([Token(hitPoints: Token.HitPoints(current: 10, maximum: 20))])

        dungeon.setHitPointMaximum(25, forKey: keys[0])

        #expect(dungeon.tokens[keys[0]]?.hitPoints == Token.HitPoints(current: 15, maximum: 25))
    }
}
