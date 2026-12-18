//
//  Dungeon+TokensTests.swift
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
struct DungeonAddTokenForCreatureTests {
    @Test
    func `addToken(forCreature:) adds token`() {
        let dungeon = Dungeon()
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        let key = dungeon.addToken(forCreature: creature)
        #expect(!dungeon.tokens.isEmpty)
        #expect(dungeon.tokens[key] != nil)
        #expect(dungeon.tokens[key]?.position == .zero)
    }

    @Test
    func `addToken(forCreature:at:) adds token at given position`() {
        let dungeon = Dungeon()
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        let key = dungeon.addToken(forCreature: creature, at: CGPoint(x: 150, y: 250))
        #expect(!dungeon.tokens.isEmpty)
        #expect(dungeon.tokens[key] != nil)
        #expect(dungeon.tokens[key]?.position == CGPoint(x: 150, y: 250))
    }

    @Test
    func `addToken(forCreature:) uses creature token image`() throws {
        let dungeon = Dungeon()
        // Tests run in parallel, so use a unique source here otherwise the token existing changes other tests.
        let creature = Creature(
            name: "Goblin Warrior",
            source: UUID().uuidString,
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"], to: tokenURL)

        let key = dungeon.addToken(forCreature: creature)
        #expect(!dungeon.tokens.isEmpty)
        #expect(dungeon.tokens[key] != nil)
        #expect(dungeon.tokens[key]?.fileWrapper != nil)
        #expect(dungeon.tokens[key]?.fileWrapper.isRegularFile == true)
        #expect(dungeon.tokens[key]?.fileWrapper.preferredFilename == "Goblin Warrior.webp")
        #expect(dungeon.tokens[key]?.fileWrapper.filename == dungeon.tokens[key]?.fileWrapper.preferredFilename)
        #expect(dungeon.tokens[key]?.fileWrapper.fileAttributes.isEmpty == false)
        #expect(dungeon.tokens[key]?.fileWrapper.regularFileContents != nil)
    }

    @Test
    func `addToken(forCreature:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        dungeon.addToken(forCreature: creature)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Token")
    }

    @Test
    func `addToken(forCreature:) undo removes token from tokens`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        dungeon.addToken(forCreature: creature)
        undoManager.undo()
        #expect(dungeon.tokens.isEmpty)
    }

    @Test
    func `addToken(forCreature:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        dungeon.addToken(forCreature: creature)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Token")
    }

    @Test
    func `addToken(forCreature:) undo then redo restores token`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        let key = dungeon.addToken(forCreature: creature)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[key] != nil)
    }
}

@MainActor
struct DungeonAddTokenFromURLTests {
    @Test
    func `addToken(fromSecurityScopedResource:) adds token`() throws {
        let dungeon = Dungeon()
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        let key = try dungeon.addToken(fromSecurityScopedResource: url)
        #expect(!dungeon.tokens.isEmpty)
        #expect(dungeon.tokens[key] != nil)
    }

    @Test
    func `addToken(fromSecurityScopedResource:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        try dungeon.addToken(fromSecurityScopedResource: url)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Import Token")
    }

    @Test
    func `addToken(fromSecurityScopedResource:) undo removes token from tokens`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        try dungeon.addToken(fromSecurityScopedResource: url)
        undoManager.undo()
        #expect(dungeon.tokens.isEmpty)
    }

    @Test
    func `addToken(fromSecurityScopedResource:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        try dungeon.addToken(fromSecurityScopedResource: url)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Import Token")
    }

    @Test
    func `addToken(fromSecurityScopedResource:) undo then redo restores token`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        let key = try dungeon.addToken(fromSecurityScopedResource: url)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[key] != nil)
    }
}

@MainActor
struct DungeonAddTokensTests {
    @Test
    func `addTokens(_:) adds token`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 100, y: 100)),
        ]
        let keys = dungeon.addTokens(tokens)
        #expect(keys.count == 1)

        #expect(dungeon.tokens[keys[0]] == tokens[0])
    }

    @Test
    func `addTokens(_:) adds multiple tokens`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
        ]
        let keys = dungeon.addTokens(tokens)
        #expect(keys.count == 2)

        #expect(dungeon.tokens.count == 2)
        #expect(dungeon.tokens[keys[0]] == tokens[0])
        #expect(dungeon.tokens[keys[1]] == tokens[1])
    }

    @Test
    func `addTokens(_:) uses provided keys`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
        ]
        let keys = OrderedSet([Dungeon.Key(), Dungeon.Key()])
        let added = dungeon.addTokens(tokens, forKeys: keys)

        #expect(added == keys)

        #expect(dungeon.tokens.count == 2)
        #expect(dungeon.tokens[keys[0]] == tokens[0])
        #expect(dungeon.tokens[keys[1]] == tokens[1])
    }

    @Test
    func `addTokens(_:) sets selection to added tokens`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
        ])
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:) replaces selection`() {
        let dungeon = Dungeon()
        dungeon.addTokens([
            Token(position: CGPoint(x: 100, y: 100)),
        ])

        let keys = dungeon.addTokens([
            Token(position: CGPoint(x: 200, y: 200)),
        ])
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:selection:) sets selection`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
        ])

        dungeon.addTokens([
            Token(position: CGPoint(x: 300, y: 300)),
        ], selecting: [keys[0]])
        #expect(dungeon.selection == [keys[0]])
    }

    @Test
    func `addTokens(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addTokens([Token()])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Tokens")
    }

    @Test
    func `addTokens(_:actionName:) registers undo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addTokens([Token()],
                          actionName: "Add Player")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Player")
    }

    @Test
    func `addTokens(_:) undo removes token`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addTokens([Token()])
        undoManager.undo()
        #expect(dungeon.tokens.isEmpty)
    }

    @Test
    func `addTokens(_:) undo restores previous selection`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 100, y: 100)),
            ])
        }

        dungeon.addTokens([
            Token(position: CGPoint(x: 200, y: 200)),
        ])
        undoManager.undo()
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addTokens([Token()])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Tokens")
    }

    @Test
    func `addTokens(_:actionName:) undo registers redo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addTokens([Token()],
                          actionName: "Add Player")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Player")
    }

    @Test
    func `addTokens(_:) redo restores token and selection`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = [
            Token(position: CGPoint(x: 100, y: 100)),
        ]
        let keys = dungeon.addTokens(tokens)

        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[keys[0]] == tokens[0])
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:within:) retains position when token fits within rect`() {
        let dungeon = Dungeon()
        let token = Token(position: CGPoint(x: 75, y: 75),
                          size: CGSize(width: 50, height: 50))

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let keys = dungeon.addTokens([token], within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == token.position)
    }

    @Test
    func `addTokens(_:within:) retains positions when all tokens fit within rect`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 75, y: 75),
                  size: CGSize(width: 50, height: 50)),
            Token(position: CGPoint(x: 125, y: 125),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let keys = dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == tokens[0].position)
        #expect(dungeon.tokens[keys[1]]?.position == tokens[1].position)
    }

    @Test
    func `addTokens(_:within:) repositions snapped token to snapped rect center`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 525, y: 525),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 100, y: 100, width: 350, height: 350)
        let keys = dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 275, y: 275))
    }

    @Test
    func `addTokens(_:within:) repositions snapped token`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 525, y: 525),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 100, y: 100, width: 300, height: 300)
        let keys = dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 275, y: 275))
    }

    @Test
    func `addTokens(_:within:) repositions unsnapped token`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 520, y: 520),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 100, y: 100, width: 350, height: 350)
        let keys = dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 270, y: 270))
    }

    @Test
    func `addTokens(_:within:) repositions snapped tokens centered in rect retaining relative positions`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 425, y: 425),
                  size: CGSize(width: 50, height: 50)),
            Token(position: CGPoint(x: 625, y: 525),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 100, y: 100, width: 350, height: 350)
        let keys = dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 175, y: 225))
        #expect(dungeon.tokens[keys[1]]?.position == CGPoint(x: 375, y: 325))
    }

    @Test
    func `addTokens(_:within:) repositions snapped tokens centered in unsnapped rect`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 425, y: 425),
                  size: CGSize(width: 50, height: 50)),
            Token(position: CGPoint(x: 625, y: 525),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 100, y: 100, width: 300, height: 300)
        let keys = dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 175, y: 225))
        #expect(dungeon.tokens[keys[1]]?.position == CGPoint(x: 375, y: 325))
    }

    @Test
    func `addTokens(_:within:) repositions all tokens when any falls outside rect`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 25, y: 25),
                  size: CGSize(width: 50, height: 50)),
            Token(position: CGPoint(x: 525, y: 525),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 0, y: 0, width: 250, height: 250)
        let keys = dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: -125, y: -125))
        #expect(dungeon.tokens[keys[1]]?.position == CGPoint(x: 375, y: 375))
    }
}

@MainActor
struct DungeonMoveTokensTests {
    @Test
    func `moveTokens(_:by:) moves tokens by offset`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 10, y: 10)),
        ]
        let keys = dungeon.addTokens(tokens)

        let movedTokens = dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        #expect(movedTokens == tokens)

        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 15, y: 15))
    }

    @Test
    func `moveTokens(_:by:) does not update tokens not in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.moveTokens([Dungeon.Key()], by: CGSize(width: 5, height: 5))
        #expect(!undoManager.canUndo)
    }

    @Test
    func `moveTokens(_:by:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 10, y: 10)),
            ])
        }

        dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Move")
    }

    @Test
    func `moveTokens(_:by:) undo moves tokens back to original position`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 10, y: 10)),
            ])
        }

        let movedTokens = dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        undoManager.undo()
        #expect(dungeon.tokens[keys[0]]?.position == movedTokens[0].position)
    }

    @Test
    func `moveTokens(_:by:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 10, y: 10)),
            ])
        }

        dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Move")
    }

    @Test
    func `moveTokens(_:by:) redo moves tokens to offset position`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 10, y: 10)),
            ])
        }

        dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 15, y: 15))
    }
}

@MainActor
struct DungeonRemoveTokensTests {
    @Test
    func `removeTokens(_:) removes token`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 100, y: 100)),
        ]
        let keys = dungeon.addTokens(tokens)
        let removed = dungeon.removeTokens(keys)
        #expect(removed == tokens)

        #expect(dungeon.tokens.isEmpty)
    }

    @Test
    func `removeTokens(_:) only removes tokens that exist in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.removeTokens([Dungeon.Key()]).isEmpty)
        #expect(dungeon.tokens.isEmpty)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `removeTokens(_:) removes mulitple tokens`() {
        let dungeon = Dungeon()
        let tokens = [
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
            Token(position: CGPoint(x: 300, y: 300)),
        ]
        let keys = dungeon.addTokens(tokens)
        let removed = dungeon.removeTokens([keys[0], keys[2]])
        #expect(removed == [tokens[0], tokens[2]])

        #expect(dungeon.tokens.count == 1)
        #expect(dungeon.tokens[keys[1]] != nil)
    }

    @Test
    func `removeTokens(_:) removes token from selection`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
        ])

        dungeon.removeTokens([keys[0]])
        #expect(dungeon.selection == [keys[1]])
    }

    @Test
    func `removeTokens(_:selection:) sets selection`() {
        let dungeon = Dungeon()
        let keys = dungeon.addTokens([
            Token(position: CGPoint(x: 100, y: 100)),
            Token(position: CGPoint(x: 200, y: 200)),
        ])

        dungeon.addTokens([
            Token(position: CGPoint(x: 300, y: 300)),
        ])

        dungeon.removeTokens([keys[0]], selecting: [keys[1]])
        #expect(dungeon.selection == [keys[1]])
    }

    @Test
    func `removeTokens(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }

        dungeon.removeTokens(keys)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Tokens")
    }

    @Test
    func `removeTokens(_:actionName:) registers undo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }

        dungeon.removeTokens(keys, actionName: "Remove Player")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Player")
    }

    @Test
    func `removeTokens(_:) undo restores token`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }

        dungeon.removeTokens(keys)
        undoManager.undo()
        #expect(dungeon.tokens[keys[0]] != nil)
    }

    @Test
    func `removeTokens(_:) undo restores selection`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }
        dungeon.removeTokens(keys)
        undoManager.undo()
        #expect(dungeon.selection == keys)
    }

    @Test
    func `removeTokens(_:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }

        dungeon.removeTokens(keys)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Tokens")
    }

    @Test
    func `removeTokens(_:actionName:) undo registers redo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }

        dungeon.removeTokens(keys, actionName: "Remove Player")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Player")
    }

    @Test
    func `removeTokens(_:) redo removes token again`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([Token()])
        }

        dungeon.removeTokens(keys)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens.isEmpty)
        #expect(dungeon.selection.isEmpty)
    }

    @Test
    func `removeTokens(_:) redo restores selection again`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addTokens([
                Token(position: CGPoint(x: 100, y: 100)),
                Token(position: CGPoint(x: 200, y: 200)),
            ])
        }

        dungeon.removeTokens([keys[0]])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.selection == [keys[1]])
    }
}
