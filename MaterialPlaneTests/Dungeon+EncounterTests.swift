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

@MainActor
struct DungeonHitPointsUndoTests {
    private let dungeon = Dungeon()
    private let undoManager = UndoManager()

    init() {
        dungeon.undoManager = undoManager
        // Each change is its own undo group, as each would be in its own event in the app.
        undoManager.groupsByEvent = false
    }

    /// Add a token without registering undo.
    private func addToken(_ token: Token) -> Dungeon.Key {
        undoManager.withoutUndoRegistration {
            dungeon.addTokens([token])[0]
        }
    }

    /// Perform a change in its own undo group.
    private func change(_ body: () -> Void) {
        undoManager.beginUndoGrouping()
        body()
        undoManager.endUndoGrouping()
    }

    @Test
    func `damage(_:forKey:) undo and redo`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(maximum: 20)))

        change { dungeon.damage(7, forKey: key) }
        #expect(undoManager.undoActionName == "Damage")

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 20, maximum: 20))
        #expect(!undoManager.canUndo)
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Damage")

        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 13, maximum: 20))
        #expect(undoManager.canUndo)
        #expect(!undoManager.canRedo)
        #expect(undoManager.undoActionName == "Damage")

        // And again, since redo registers the undo afresh.
        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 20, maximum: 20))
        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 13, maximum: 20))
    }

    @Test
    func `heal(_:forKey:) undo and redo`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(current: 5, maximum: 20)))

        change { dungeon.heal(4, forKey: key) }
        #expect(undoManager.undoActionName == "Heal")

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 5, maximum: 20))
        #expect(undoManager.redoActionName == "Heal")

        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 9, maximum: 20))
        #expect(undoManager.undoActionName == "Heal")
    }

    @Test
    func `damage(_:forKey:) undo restores hit points lost below zero`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(current: 5, maximum: 20)))

        change { dungeon.damage(50, forKey: key) }
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 0, maximum: 20))

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 5, maximum: 20))
    }

    @Test
    func `heal(_:forKey:) undo restores hit points capped at maximum`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(current: 18, maximum: 20)))

        change { dungeon.heal(50, forKey: key) }
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 20, maximum: 20))

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 18, maximum: 20))
    }

    @Test
    func `changes that leave hit points the same do not register undo`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(current: 0, maximum: 20)))

        // Not in undo groups, since an empty group can itself be undone.
        dungeon.damage(5, forKey: key)
        dungeon.damage(0, forKey: key)
        dungeon.heal(0, forKey: key)
        dungeon.setHitPointMaximum(20, forKey: key)

        #expect(!undoManager.canUndo)
    }

    @Test
    func `sequence of changes undo and redo in order`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(maximum: 20)))

        change { dungeon.damage(8, forKey: key) }
        change { dungeon.heal(3, forKey: key) }
        change { dungeon.damage(10, forKey: key) }
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 5, maximum: 20))

        #expect(undoManager.undoActionName == "Damage")
        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 15, maximum: 20))

        #expect(undoManager.undoActionName == "Heal")
        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 12, maximum: 20))

        #expect(undoManager.undoActionName == "Damage")
        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 20, maximum: 20))
        #expect(!undoManager.canUndo)

        #expect(undoManager.redoActionName == "Damage")
        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 12, maximum: 20))

        #expect(undoManager.redoActionName == "Heal")
        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 15, maximum: 20))

        #expect(undoManager.redoActionName == "Damage")
        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 5, maximum: 20))
        #expect(!undoManager.canRedo)
    }

    @Test
    func `new change after undo clears redo`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(maximum: 20)))

        change { dungeon.damage(8, forKey: key) }
        undoManager.undo()
        change { dungeon.damage(3, forKey: key) }

        #expect(!undoManager.canRedo)
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 17, maximum: 20))
    }

    @Test
    func `changes to different tokens undo separately`() {
        let key1 = addToken(Token(hitPoints: Token.HitPoints(maximum: 20)))
        let key2 = addToken(Token(hitPoints: Token.HitPoints(maximum: 30)))

        change { dungeon.damage(5, forKey: key1) }
        change { dungeon.damage(6, forKey: key2) }

        undoManager.undo()
        #expect(dungeon.tokens[key1]?.hitPoints == Token.HitPoints(current: 15, maximum: 20))
        #expect(dungeon.tokens[key2]?.hitPoints == Token.HitPoints(current: 30, maximum: 30))

        undoManager.undo()
        #expect(dungeon.tokens[key1]?.hitPoints == Token.HitPoints(current: 20, maximum: 20))

        undoManager.redo()
        undoManager.redo()
        #expect(dungeon.tokens[key1]?.hitPoints == Token.HitPoints(current: 15, maximum: 20))
        #expect(dungeon.tokens[key2]?.hitPoints == Token.HitPoints(current: 24, maximum: 30))
    }

    @Test
    func `setHitPointMaximum(_:forKey:) undo and redo`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(current: 10, maximum: 20)))

        change { dungeon.setHitPointMaximum(25, forKey: key) }
        #expect(undoManager.undoActionName == "Hit Point Maximum")

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 10, maximum: 20))
        #expect(undoManager.redoActionName == "Hit Point Maximum")

        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 15, maximum: 25))
    }

    @Test
    func `setHitPointMaximum(_:forKey:) undo restores current hit points lost below zero`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(current: 3, maximum: 20)))

        change { dungeon.setHitPointMaximum(10, forKey: key) }
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 0, maximum: 10))

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 3, maximum: 20))
    }

    @Test
    func `setHitPointMaximum(_:forKey:) undo stops tracking hit points`() {
        let key = addToken(Token())

        change { dungeon.setHitPointMaximum(30, forKey: key) }

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == nil)

        undoManager.redo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 30, maximum: 30))
    }

    @Test
    func `undo of removing a token restores its hit points`() {
        let key = addToken(Token(hitPoints: Token.HitPoints(maximum: 20)))

        change { dungeon.damage(8, forKey: key) }
        change { dungeon.removeTokens([key]) }

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 12, maximum: 20))

        undoManager.undo()
        #expect(dungeon.tokens[key]?.hitPoints == Token.HitPoints(current: 20, maximum: 20))

        undoManager.redo()
        undoManager.redo()
        #expect(dungeon.tokens[key] == nil)
    }
}
