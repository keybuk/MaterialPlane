//
//  DungeonTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import OrderedCollections
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

struct DungeonInitTests {
    @Test
    func `init() sets default gridSize`() {
        let dungeon = Dungeon()
        #expect(dungeon.gridSize == .square(50))
    }

    @Test
    func `init() sets default cameras`() {
        let dungeon = Dungeon()
        #expect(dungeon.camera[.dungeonMaster] == Camera())
        #expect(dungeon.camera[.player] == Camera())
    }

    @Test
    func `init() sets empty maps, tokens and selection`() {
        let dungeon = Dungeon()
        #expect(dungeon.maps.isEmpty)
        #expect(dungeon.tokens.isEmpty)
        #expect(dungeon.selection.isEmpty)
    }
}

struct DungeonAddMapTests {
    @Test
    func `addMap(fromSecurityScopedResource:) adds map`() throws {
        let dungeon = Dungeon()
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let key = try dungeon.addMap(fromSecurityScopedResource: url)
        #expect(!dungeon.maps.isEmpty)
        #expect(dungeon.maps[key] != nil)
    }

    @Test
    func `addMap(fromSecurityScopedResource:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        try dungeon.addMap(fromSecurityScopedResource: url)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Import Map")
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo removes map from maps`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        try dungeon.addMap(fromSecurityScopedResource: url)
        undoManager.undo()
        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        try dungeon.addMap(fromSecurityScopedResource: url)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Import Map")
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo then redo restores map`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let key = try dungeon.addMap(fromSecurityScopedResource: url)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[key] != nil)
    }
}

struct DungeeonAddMapsTests {
    @Test
    func `addMaps(_:) adds map`() {
        let dungeon = Dungeon()
        let maps = [
            Map(name: "map", contentType: .jpeg),
        ]
        let keys = dungeon.addMaps(maps)
        #expect(keys.count == 1)

        #expect(dungeon.maps[keys[0]] == maps[0])
    }

    @Test
    func `addMaps(_:) adds multiple maps`() {
        let dungeon = Dungeon()
        let maps = [
            Map(name: "map1", contentType: .jpeg),
            Map(name: "map2", contentType: .jpeg),
        ]
        let keys = dungeon.addMaps(maps)
        #expect(keys.count == 2)

        #expect(dungeon.maps.count == 2)
        #expect(dungeon.maps[keys[0]] == maps[0])
        #expect(dungeon.maps[keys[1]] == maps[1])
    }

    @Test
    func `addMaps(_:forKeys:) uses provided keys`() {
        let dungeon = Dungeon()
        let maps = [
            Map(name: "map1", contentType: .jpeg),
            Map(name: "map2", contentType: .jpeg),
        ]
        let keys = OrderedSet([Dungeon.Key(), Dungeon.Key()])
        let addedKeys = dungeon.addMaps(maps, forKeys: keys)

        #expect(addedKeys == keys)

        #expect(dungeon.maps.count == 2)
        #expect(dungeon.maps[keys[0]] == maps[0])
        #expect(dungeon.maps[keys[1]] == maps[1])
    }

    @Test
    func `addMaps(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([
            Map(name: "map", contentType: .jpeg),
        ])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Maps")
    }

    @Test
    func `addMaps(_:actionName:) registers undo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([
            Map(name: "map", contentType: .jpeg),
        ], actionName: "Add Castle")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Castle")
    }

    @Test
    func `addMaps(_:) undo removes map`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([
            Map(name: "map", contentType: .jpeg),
        ])
        undoManager.undo()
        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `addMaps(_:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([
            Map(name: "map", contentType: .jpeg),
        ])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Maps")
    }

    @Test
    func `addMaps(_:actionName:) undo registers redo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([
            Map(name: "map", contentType: .jpeg),
        ], actionName: "Add Castle")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Castle")
    }

    @Test
    func `addMaps(_:) redo restores map`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let maps = [
            Map(name: "map", contentType: .jpeg),
        ]
        let keys = dungeon.addMaps(maps)

        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[keys[0]] == maps[0])
    }
}

struct DungeonRemoveMapsTests {
    @Test
    func `removeMaps(_:) removes map`() {
        let dungeon = Dungeon()
        let maps = [
            Map(name: "map", contentType: .jpeg),
        ]
        let keys = dungeon.addMaps(maps)
        let removed = dungeon.removeMaps(keys)
        #expect(removed == maps)

        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `removeMaps(_:) only removes maps that exist in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.removeMaps([Dungeon.Key()]).isEmpty)
        #expect(dungeon.maps.isEmpty)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `removeMaps(_:) removes multiple maps`() {
        let dungeon = Dungeon()
        let maps = [
            Map(name: "map1", contentType: .jpeg),
            Map(name: "map2", contentType: .jpeg),
            Map(name: "map3", contentType: .jpeg),
        ]
        let keys = dungeon.addMaps(maps)
        let removed = dungeon.removeMaps([keys[0], keys[2]])
        #expect(removed == [maps[0], maps[2]])

        #expect(dungeon.maps.count == 1)
        #expect(dungeon.maps[keys[1]] != nil)
    }

    @Test
    func `removeMaps(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.removeMaps(keys)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Maps")
    }

    @Test
    func `removeMaps(_:actionName:) registers undo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.removeMaps(keys, actionName: "Remove Castle")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Castle")
    }

    @Test
    func `removeMaps(_:) undo restores map`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.removeMaps(keys)
        undoManager.undo()
        #expect(dungeon.maps[keys[0]] != nil)
    }

    @Test
    func `removeMap(_:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.removeMaps(keys)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Maps")
    }

    @Test
    func `removeMap(_:actionName:) undo registers redo action with given name`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.removeMaps(keys, actionName: "Remove Castle")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Castle")
    }

    @Test
    func `removeMap(_:) redo removes map again`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.removeMaps(keys)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps.isEmpty)
    }
}

struct DungeonScaleMapTests {
    @Test
    func `scaleMap(_:scale:anchorPoint:) updates map scale and anchorPoint`() {
        let dungeon = Dungeon()
        let maps = [
            Map(name: "map", contentType: .jpeg),
        ]
        let keys = dungeon.addMaps(maps)
        let scaledMap = dungeon.scaleMap(keys[0],
                                         scale: .square(2),
                                         anchorPoint: CGPoint(x: 0.25, y: 0.75))
        #expect(scaledMap == maps[0])

        #expect(dungeon.maps[keys[0]]?.scale == .square(2))
        #expect(dungeon.maps[keys[0]]?.anchorPoint == CGPoint(x: 0.25, y: 0.75))
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) does nothing when map is not in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.scaleMap(Dungeon.Key(), scale: .square(2), anchorPoint: .zero) == nil)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.scaleMap(keys[0], scale: .square(2), anchorPoint: CGPoint(x: 0.25, y: 0.75))
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Scale Map")
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) undo restores original scale and anchorPoint`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map",
                    contentType: .jpeg,
                    anchorPoint: CGPoint(x: 0.25, y: 0.75),
                    scale: .square(2)),
            ])
        }

        let scaledMap = dungeon.scaleMap(keys[0], scale: .square(3), anchorPoint: CGPoint(x: 0.75, y: 0.25))
        undoManager.undo()
        #expect(dungeon.maps[keys[0]]?.scale == scaledMap?.scale)
        #expect(dungeon.maps[keys[0]]?.anchorPoint == scaledMap?.anchorPoint)
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) undo registers redo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.scaleMap(keys[0], scale: .square(2), anchorPoint: CGPoint(x: 0.25, y: 0.75))
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Scale Map")
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) redo restores scale and anchorPoint`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = undoManager.withoutUndoRegistration {
            dungeon.addMaps([
                Map(name: "map", contentType: .jpeg),
            ])
        }

        dungeon.scaleMap(keys[0], scale: .square(2), anchorPoint: CGPoint(x: 0.25, y: 0.75))
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[keys[0]]?.scale == .square(2))
        #expect(dungeon.maps[keys[0]]?.anchorPoint == CGPoint(x: 0.25, y: 0.75))
    }
}

struct DungeonAddTokensTests {
    @Test
    func `addTokens(_:) adds token`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]
        let keys = try dungeon.addTokens(tokens)
        #expect(keys.count == 1)

        #expect(dungeon.tokens[keys[0]] == tokens[0])
    }

    @Test
    func `addTokens(_:) adds multiple tokens`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]
        let keys = try dungeon.addTokens(tokens)
        #expect(keys.count == 2)

        #expect(dungeon.tokens.count == 2)
        #expect(dungeon.tokens[keys[0]] == tokens[0])
        #expect(dungeon.tokens[keys[1]] == tokens[1])
    }

    @Test
    func `addTokens(_:) uses provided keys`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]
        let keys = OrderedSet([Dungeon.Key(), Dungeon.Key()])
        let added = try dungeon.addTokens(tokens, forKeys: keys)

        #expect(added == keys)

        #expect(dungeon.tokens.count == 2)
        #expect(dungeon.tokens[keys[0]] == tokens[0])
        #expect(dungeon.tokens[keys[1]] == tokens[1])
    }

    @Test
    func `addTokens(_:) sets selection to added tokens`() throws {
        let dungeon = Dungeon()
        let keys = try dungeon.addTokens([
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:) replaces selection`() throws {
        let dungeon = Dungeon()
        try dungeon.addTokens([
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        let keys = try dungeon.addTokens([
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:selection:) sets selection`() throws {
        let dungeon = Dungeon()
        let keys = try dungeon.addTokens([
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        try dungeon.addTokens([
            Token(name: "token3", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ], selecting: [keys[0]])
        #expect(dungeon.selection == [keys[0]])
    }

    @Test
    func `addTokens(_:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addTokens([
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Tokens")
    }

    @Test
    func `addTokens(_:actionName:) registers undo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addTokens([
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ], actionName: "Add Player")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Add Player")
    }

    @Test
    func `addTokens(_:) undo removes token`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addTokens([
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        undoManager.undo()
        #expect(dungeon.tokens.isEmpty)
    }

    @Test
    func `addTokens(_:) undo restores previous selection`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        try dungeon.addTokens([
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        undoManager.undo()
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addTokens([
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Tokens")
    }

    @Test
    func `addTokens(_:actionName:) undo registers redo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addTokens([
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ], actionName: "Add Player")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Player")
    }

    @Test
    func `addTokens(_:) redo restores token and selection`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = [
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]
        let keys = try dungeon.addTokens(tokens)

        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[keys[0]] == tokens[0])
        #expect(dungeon.selection == keys)
    }

    @Test
    func `addTokens(_:within:) retains position when token fits within rect`() throws {
        let dungeon = Dungeon()
        let token = Token(name: "token",
                          fileWrapper: FileWrapper(regularFileWithContents: Data()),
                          position: CGPoint(x: 50, y: 50),
                          size: CGSize(width: 50, height: 50))

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let keys = try dungeon.addTokens([token], within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == token.position)
    }

    @Test
    func `addTokens(_:within:) retains positions when all tokens fit within rect`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token1",
                  fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 50, y: 50),
                  size: CGSize(width: 50, height: 50)),
            Token(name: "token2",
                  fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 100, y: 100),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let keys = try dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == tokens[0].position)
        #expect(dungeon.tokens[keys[1]]?.position == tokens[1].position)
    }

    @Test
    func `addTokens(_:within:) repositions token when it falls outside rect`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token",
                  fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 500, y: 500),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 100, y: 100, width: 300, height: 300)
        let keys = try dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 200, y: 200))
    }

    @Test
    func `addTokens(_:within:) repositions tokens centered in rect retaining relative positions`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 500, y: 500),
                  size: CGSize(width: 50, height: 50)),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 600, y: 500),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 0, y: 0, width: 300, height: 300)
        let keys = try dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 50, y: 100))
        #expect(dungeon.tokens[keys[1]]?.position == CGPoint(x: 150, y: 100))
    }

    @Test
    func `addTokens(_:within:) repositions all tokens when any falls outside rect`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 50, y: 50),
                  size: CGSize(width: 50, height: 50)),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 500, y: 500),
                  size: CGSize(width: 50, height: 50)),
        ]

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let keys = try dungeon.addTokens(tokens, within: rect)
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: -150, y: -150))
        #expect(dungeon.tokens[keys[1]]?.position == CGPoint(x: 300, y: 300))
    }
}

struct DungeonRemoveTokensTests {
    @Test
    func `removeTokens(_:) removes token`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]
        let keys = try dungeon.addTokens(tokens)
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
    func `removeTokens(_:) removes mulitple tokens`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token3", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]
        let keys = try dungeon.addTokens(tokens)
        let removed = dungeon.removeTokens([keys[0], keys[2]])
        #expect(removed == [tokens[0], tokens[2]])

        #expect(dungeon.tokens.count == 1)
        #expect(dungeon.tokens[keys[1]] != nil)
    }

    @Test
    func `removeTokens(_:) removes token from selection`() throws {
        let dungeon = Dungeon()
        let keys = try dungeon.addTokens([
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        dungeon.removeTokens([keys[0]])
        #expect(dungeon.selection == [keys[1]])
    }

    @Test
    func `removeTokens(_:selection:) sets selection`() throws {
        let dungeon = Dungeon()
        let keys = try dungeon.addTokens([
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        try dungeon.addTokens([
            Token(name: "token3", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        dungeon.removeTokens([keys[0]], selecting: [keys[1]])
        #expect(dungeon.selection == [keys[1]])
    }

    @Test
    func `removeTokens(_:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens(keys)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Tokens")
    }

    @Test
    func `removeTokens(_:actionName:) registers undo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens(keys, actionName: "Remove Player")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Player")
    }

    @Test
    func `removeTokens(_:) undo restores token`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens(keys)
        undoManager.undo()
        #expect(dungeon.tokens[keys[0]] != nil)
    }

    @Test
    func `removeTokens(_:) undo restores selection`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }
        dungeon.removeTokens(keys)
        undoManager.undo()
        #expect(dungeon.selection == keys)
    }

    @Test
    func `removeTokens(_:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens(keys)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Tokens")
    }

    @Test
    func `removeTokens(_:actionName:) undo registers redo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens(keys, actionName: "Remove Player")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Player")
    }

    @Test
    func `removeTokens(_:) redo removes token again`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens(keys)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens.isEmpty)
        #expect(dungeon.selection.isEmpty)
    }

    @Test
    func `removeTokens(_:) redo restores selection again`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens([keys[0]])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.selection == [keys[1]])
    }
}

struct DungeonMoveTokensTests {
    @Test
    func `moveTokens(_:by:) moves tokens by offset`() throws {
        let dungeon = Dungeon()
        let tokens = [
            Token(name: "token",
                  fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 10, y: 10)),
        ]
        let keys = try dungeon.addTokens(tokens)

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
    func `moveTokens(_:by:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ])
        }

        dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Move")
    }

    @Test
    func `moveTokens(_:by:) undo moves tokens back to original position`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ])
        }

        let movedTokens = dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        undoManager.undo()
        #expect(dungeon.tokens[keys[0]]?.position == movedTokens[0].position)
    }

    @Test
    func `moveTokens(_:by:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ])
        }

        dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Move")
    }

    @Test
    func `moveTokens(_:by:) redo moves tokens to offset position`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ])
        }

        dungeon.moveTokens(keys, by: CGSize(width: 5, height: 5))
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[keys[0]]?.position == CGPoint(x: 15, y: 15))
    }
}

struct DungeonSelectTests {
    @Test
    func `select(_:) sets selection`() throws {
        let dungeon = Dungeon()
        let keys = try dungeon.addTokens([
            Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        dungeon.select([keys[0]])
        #expect(dungeon.selection == [keys[0]])
    }

    @Test
    func `select(_:) does nothing when selection is unchanged`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.select([keys[0]])
        #expect(!undoManager.canUndo)
    }

    @Test
    func `select(_:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.select([keys[0]])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Selection")
    }

    @Test
    func `select(_:) undo restores previous selection`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.select([keys[0]])
        undoManager.undo()
        #expect(dungeon.selection == keys)
    }

    @Test
    func `select(_:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.select([keys[0]])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Selection")
    }

    @Test
    func `select(_:) redo restores new selection`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let keys = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.select([keys[0]])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.selection == [keys[0]])
    }
}
