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

private class BundleLocator: NSObject {}

struct DungeonInitTests {
    @Test
    func `init(id:) assigns the given id`() {
        let id = UUID()
        let dungeon = Dungeon(id: id)
        #expect(dungeon.id == id)
    }

    @Test
    func `init() assigns a unique id each time`() {
        let a = Dungeon()
        let b = Dungeon()
        #expect(a.id != b.id)
    }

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
    func `init() sets empty maps, tokens and selectedTokens`() {
        let dungeon = Dungeon()
        #expect(dungeon.maps.isEmpty)
        #expect(dungeon.tokens.isEmpty)
        #expect(dungeon.selectedTokens.isEmpty)
    }
}

struct DungeonAddMapTests {
    private var mapURL: URL {
        get throws {
            let url = try #require(
                Bundle(for: BundleLocator.self)
                    .url(forResource: "map-winter-camp-day-23x16", withExtension: "jpg"),
                "Missing test resource",
            )

            let bookmarkData = try url.bookmarkData(
                options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
            )

            var isStale = false
            return try URL(resolvingBookmarkData: bookmarkData,
                           options: .withSecurityScope,
                           bookmarkDataIsStale: &isStale)
        }
    }

    @Test
    func `addMap(fromSecurityScopedResource:) adds map`() throws {
        let dungeon = Dungeon()
        let map = try dungeon.addMap(fromSecurityScopedResource: mapURL)
        #expect(!dungeon.maps.isEmpty)
        #expect(dungeon.maps[map.id] != nil)
    }

    @Test
    func `addMap(fromSecurityScopedResource:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addMap(fromSecurityScopedResource: mapURL)
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Import Map")
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo removes map from maps`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addMap(fromSecurityScopedResource: mapURL)
        undoManager.undo()
        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addMap(fromSecurityScopedResource: mapURL)
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Import Map")
    }

    @Test
    func `addMap(fromSecurityScopedResource:) undo then redo restores map`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try dungeon.addMap(fromSecurityScopedResource: mapURL)
        undoManager.undo()
        undoManager.redo()
        #expect(!dungeon.maps.isEmpty)
        #expect(dungeon.maps[map.id] != nil)
    }
}

struct DungeeonAddMapsTests {
    @Test
    func `addMaps(_:) adds map`() throws {
        let dungeon = Dungeon()
        let map = try #require(dungeon.addMaps([
            Map(id: UUID(), name: "map", contentType: .jpeg),
        ]).first)
        #expect(!dungeon.maps.isEmpty)
        #expect(dungeon.maps[map.id] != nil)
    }

    @Test
    func `addMaps(_:) adds multiple maps`() {
        let dungeon = Dungeon()
        let maps = dungeon.addMaps([
            Map(id: UUID(), name: "map1", contentType: .jpeg),
            Map(id: UUID(), name: "map2", contentType: .jpeg),
        ])
        #expect(maps.count == 2)

        #expect(dungeon.maps.count == 2)
        #expect(dungeon.maps[maps[0].id] != nil)
        #expect(dungeon.maps[maps[1].id] != nil)
    }

    @Test
    func `addMaps(_:) reassigns id map id already exists`() throws {
        let dungeon = Dungeon()
        let map = try #require(dungeon.addMaps([
            Map(id: UUID(), name: "map", contentType: .jpeg),
        ]).first)

        let addedMap = try #require(dungeon.addMaps([map]).first)
        #expect(addedMap.id != map.id)

        #expect(dungeon.maps.count == 2)
        #expect(dungeon.maps[map.id] != nil)
        #expect(dungeon.maps[addedMap.id] != nil)
    }

    @Test
    func `addMaps(_:) registers undo action`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.addMaps([
            Map(id: UUID(), name: "map", contentType: .jpeg),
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
            Map(id: UUID(), name: "map", contentType: .jpeg),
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
            Map(id: UUID(), name: "map", contentType: .jpeg),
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
            Map(id: UUID(), name: "map", contentType: .jpeg),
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
            Map(id: UUID(), name: "map", contentType: .jpeg),
        ], actionName: "Add Castle")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Castle")
    }

    @Test
    func `addMaps(_:) redo restores map`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try #require(dungeon.addMaps([
            Map(id: UUID(), name: "map", contentType: .jpeg),
        ]).first)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[map.id] != nil)
    }
}

struct DungeonRemoveMapsTests {
    @Test
    func `removeMaps(_:) removes map`() throws {
        let dungeon = Dungeon()
        let map = try #require(dungeon.addMaps([
            Map(id: UUID(), name: "map", contentType: .jpeg),
        ]).first)
        let removed = dungeon.removeMaps([map.id])
        #expect(Set(removed.map(\.id)) == [map.id])
        #expect(dungeon.maps.isEmpty)
    }

    @Test
    func `removeMaps(_:) only removes maps that exist in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.removeMaps([UUID()]).isEmpty)
        #expect(dungeon.maps.isEmpty)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `removeMaps(_:) removes multiple maps`() {
        let dungeon = Dungeon()
        let maps = dungeon.addMaps([
            Map(id: UUID(), name: "map1", contentType: .jpeg),
            Map(id: UUID(), name: "map2", contentType: .jpeg),
            Map(id: UUID(), name: "map3", contentType: .jpeg),
        ])
        let removed = dungeon.removeMaps([maps[0].id, maps[2].id])
        #expect(Set(removed.map(\.id)) == [maps[0].id, maps[2].id])
        #expect(dungeon.maps.count == 1)
        #expect(dungeon.maps[maps[1].id] != nil)
    }

    @Test
    func `removeMaps(_:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.removeMaps([map.id])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Maps")
    }

    @Test
    func `removeMaps(_:actionName:) registers undo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.removeMaps([map.id], actionName: "Remove Castle")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Castle")
    }

    @Test
    func `removeMaps(_:) undo restores map`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.removeMaps([map.id])
        undoManager.undo()
        #expect(dungeon.maps[map.id] != nil)
    }

    @Test
    func `removeMap(_:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.removeMaps([map.id])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Maps")
    }

    @Test
    func `removeMap(_:actionName:) undo registers redo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.removeMaps([map.id], actionName: "Remove Castle")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Castle")
    }

    @Test
    func `removeMap(_:) redo removes map again`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.removeMaps([map.id])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[map.id] == nil)
    }
}

struct DungeonScaleMapTests {
    @Test
    func `scaleMap(_:scale:anchorPoint:) updates map scale and anchorPoint`() throws {
        let dungeon = Dungeon()
        let map = try #require(dungeon.addMaps([
            Map(id: UUID(), name: "map", contentType: .jpeg),
        ]).first)
        let updatedMap = try #require(dungeon.scaleMap(
            map.id,
            scale: .square(2),
            anchorPoint: CGPoint(x: 0.25, y: 0.75),
        ))
        #expect(dungeon.maps[map.id]?.scale == .square(2))
        #expect(dungeon.maps[map.id]?.anchorPoint == CGPoint(x: 0.25, y: 0.75))
        #expect(updatedMap.scale == dungeon.maps[map.id]?.scale)
        #expect(updatedMap.anchorPoint == dungeon.maps[map.id]?.anchorPoint)
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) does nothing when map is not in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.scaleMap(UUID(), scale: .square(2), anchorPoint: .zero) == nil)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.scaleMap(map.id, scale: .square(2), anchorPoint: CGPoint(x: 0.25, y: 0.75))
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Scale Map")
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) undo restores original scale and anchorPoint`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            var map = Map(id: UUID(), name: "map", contentType: .jpeg)
            map.scale = .square(2)
            map.anchorPoint = CGPoint(x: 0.25, y: 0.75)
            return try #require(dungeon.addMaps([map]).first)
        }

        dungeon.scaleMap(map.id, scale: .square(3), anchorPoint: CGPoint(x: 0.75, y: 0.25))
        undoManager.undo()
        #expect(dungeon.maps[map.id]?.scale == .square(2))
        #expect(dungeon.maps[map.id]?.anchorPoint == CGPoint(x: 0.25, y: 0.75))
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.scaleMap(map.id, scale: .square(2), anchorPoint: CGPoint(x: 0.25, y: 0.75))
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Scale Map")
    }

    @Test
    func `scaleMap(_:scale:anchorPoint:) redo restores scale and anchorPoint`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let map = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addMaps([
                Map(id: UUID(), name: "map", contentType: .jpeg),
            ]).first)
        }

        dungeon.scaleMap(map.id, scale: .square(2), anchorPoint: CGPoint(x: 0.25, y: 0.75))
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.maps[map.id]?.scale == .square(2))
        #expect(dungeon.maps[map.id]?.anchorPoint == CGPoint(x: 0.25, y: 0.75))
    }
}

struct DungeonAddTokensTests {
    @Test
    func `addTokens(_:) adds token`() throws {
        let dungeon = Dungeon()
        let token = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)
        #expect(!dungeon.tokens.isEmpty)
        #expect(dungeon.tokens[token.id] != nil)
    }

    @Test
    func `addTokens(_:) sets selectedTokens to added token`() throws {
        let dungeon = Dungeon()
        let token = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)
        #expect(dungeon.selectedTokens == [token.id])
    }

    @Test
    func `addTokens(_:) sets selectedTokens to added tokens`() throws {
        let dungeon = Dungeon()
        let token1 = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)
        try #require(dungeon.selectedTokens == [token1.id])

        let token2 = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)
        #expect(dungeon.selectedTokens == [token2.id])
    }

    @Test
    func `addTokens(_:selection:) sets selectedTokens`() throws {
        let dungeon = Dungeon()
        let tokens = try dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        try #require(dungeon.selectedTokens == [tokens[0].id, tokens[1].id])

        try dungeon.addTokens([
            Token(id: UUID(), name: "token3", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ], selecting: [tokens[0].id])
        #expect(dungeon.selectedTokens == [tokens[0].id])
    }

    @Test
    func `addTokens(_:) adds multiple tokens`() throws {
        let dungeon = Dungeon()
        let tokens = try dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        #expect(tokens.count == 2)

        #expect(dungeon.tokens.count == 2)
        #expect(dungeon.tokens[tokens[0].id] != nil)
        #expect(dungeon.tokens[tokens[1].id] != nil)

        #expect(dungeon.selectedTokens == [tokens[0].id, tokens[1].id])
    }

    @Test
    func `addTokens(_:) reassigns id when token id already exists`() throws {
        let dungeon = Dungeon()
        let token = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)

        let added = try #require(dungeon.addTokens([token]).first)
        #expect(added.id != token.id)

        #expect(dungeon.tokens.count == 2)
        #expect(dungeon.tokens[added.id] != nil)

        #expect(dungeon.selectedTokens == [added.id])
    }

    @Test
    func `addTokens(_:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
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
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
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
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        undoManager.undo()
        #expect(dungeon.tokens.isEmpty)
    }

    @Test
    func `addTokens(_:) undo restores previous selectedTokens`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let existing = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "existing", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }

        try dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        undoManager.undo()
        #expect(dungeon.selectedTokens == [existing.id])
    }

    @Test
    func `addTokens(_:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        try dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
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
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ], actionName: "Add Player")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Add Player")
    }

    @Test
    func `addTokens(_:) redo restores token and selectedTokens`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[token.id] != nil)
        #expect(dungeon.selectedTokens == [token.id])
    }

    @Test
    func `addTokens(_:within:) retains position when token fits within rect`() throws {
        let dungeon = Dungeon()
        var token = Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token.position = CGPoint(x: 50, y: 50)
        token.size = CGSize(width: 50, height: 50)

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let added = try dungeon.addTokens([token], within: rect)
        #expect(added[0].position == token.position)
    }

    @Test
    func `addTokens(_:within:) retains positions when all tokens fit within rect`() throws {
        let dungeon = Dungeon()
        var token1 = Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token1.position = CGPoint(x: 50, y: 50)
        token1.size = CGSize(width: 50, height: 50)
        var token2 = Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token2.position = CGPoint(x: 100, y: 100)
        token2.size = CGSize(width: 50, height: 50)

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let added = try dungeon.addTokens([token1, token2], within: rect)
        #expect(added[0].position == token1.position)
        #expect(added[1].position == token2.position)
    }

    @Test
    func `addTokens(_:within:) repositions token when it falls outside rect`() throws {
        let dungeon = Dungeon()
        var token = Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token.position = CGPoint(x: 500, y: 500)
        token.size = CGSize(width: 50, height: 50)

        let rect = CGRect(x: 100, y: 100, width: 300, height: 300)
        let added = try dungeon.addTokens([token], within: rect)
        #expect(added[0].position == CGPoint(x: 200, y: 200))
    }

    @Test
    func `addTokens(_:within:) repositions tokens centered in rect retaining relative positions`() throws {
        let dungeon = Dungeon()
        var token1 = Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token1.position = CGPoint(x: 500, y: 500)
        token1.size = CGSize(width: 50, height: 50)
        var token2 = Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token2.position = CGPoint(x: 600, y: 500)
        token2.size = CGSize(width: 50, height: 50)

        let rect = CGRect(x: 0, y: 0, width: 300, height: 300)
        let added = try dungeon.addTokens([token1, token2], within: rect)
        #expect(added[0].position == CGPoint(x: 50, y: 100))
        #expect(added[1].position == CGPoint(x: 150, y: 100))
    }

    @Test
    func `addTokens(_:within:) repositions all tokens when any falls outside rect`() throws {
        let dungeon = Dungeon()
        var token1 = Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token1.position = CGPoint(x: 50, y: 50)
        token1.size = CGSize(width: 50, height: 50)
        var token2 = Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data()))
        token2.position = CGPoint(x: 500, y: 500)
        token2.size = CGSize(width: 50, height: 50)

        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let added = try dungeon.addTokens([token1, token2], within: rect)
        #expect(added[0].position == CGPoint(x: -150, y: -150))
        #expect(added[1].position == CGPoint(x: 300, y: 300))
    }
}

struct DungeonRemoveTokensTests {
    @Test
    func `removeTokens(_:) removes token`() throws {
        let dungeon = Dungeon()
        let token = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)
        let removed = dungeon.removeTokens([token.id])
        #expect(Set(removed.map(\.id)) == [token.id])
        #expect(dungeon.tokens.isEmpty)
    }

    @Test
    func `removeTokens(_:) only removes tokens that exist in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        #expect(dungeon.removeTokens([UUID()]).isEmpty)
        #expect(dungeon.tokens.isEmpty)
        #expect(!undoManager.canUndo)
    }

    @Test
    func `removeTokens(_:) removes token from selectedTokens`() throws {
        let dungeon = Dungeon()
        let tokens = try dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        try #require(dungeon.selectedTokens == [tokens[0].id, tokens[1].id])

        dungeon.removeTokens([tokens[0].id])
        #expect(dungeon.selectedTokens == [tokens[1].id])
    }

    @Test
    func `removeTokens(_:selection:) sets selectedTokens`() throws {
        let dungeon = Dungeon()
        let tokens = try dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        let added = try #require(dungeon.addTokens([
            Token(id: UUID(), name: "token3", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ]).first)
        try #require(dungeon.selectedTokens == [added.id])

        dungeon.removeTokens([tokens[0].id], selecting: [tokens[1].id])
        #expect(dungeon.selectedTokens == [tokens[1].id])
    }

    @Test
    func `removeTokens(_:selection:) always sets selectedTokens`() throws {
        let dungeon = Dungeon()
        let tokens = try dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        dungeon.removeTokens([UUID()], selecting: [tokens[1].id])

        #expect(dungeon.selectedTokens == [tokens[1].id])
    }

    @Test
    func `removeTokens(_:) removes mulitple tokens`() throws {
        let dungeon = Dungeon()
        let tokens = try dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token3", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])
        let removed = dungeon.removeTokens([tokens[0].id, tokens[2].id])
        #expect(Set(removed.map(\.id)) == [tokens[0].id, tokens[2].id])
        #expect(dungeon.tokens.count == 1)
        #expect(dungeon.tokens[tokens[1].id] != nil)
    }

    @Test
    func `removeTokens(_:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }

        dungeon.removeTokens([token.id])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Tokens")
    }

    @Test
    func `removeTokens(_:actionName:) registers undo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }

        dungeon.removeTokens([token.id], actionName: "Remove Player")
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Remove Player")
    }

    @Test
    func `removeTokens(_:) undo restores token`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }

        dungeon.removeTokens([token.id])
        undoManager.undo()
        #expect(dungeon.tokens[token.id] != nil)
    }

    @Test
    func `removeTokens(_:) undo restores selectedTokens`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }
        dungeon.removeTokens([tokens[0].id])
        undoManager.undo()
        #expect(dungeon.selectedTokens == [tokens[0].id, tokens[1].id])
    }

    @Test
    func `removeTokens(_:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }

        dungeon.removeTokens([token.id])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Tokens")
    }

    @Test
    func `removeTokens(_:actionName:) undo registers redo action with given name`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }

        dungeon.removeTokens([token.id], actionName: "Remove Player")
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Remove Player")
    }

    @Test
    func `removeTokens(_:) redo removes token again`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }

        dungeon.removeTokens([token.id])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[token.id] == nil)
        #expect(dungeon.selectedTokens.isEmpty)
    }

    @Test
    func `removeTokens(_:) redo restores selectedTokens again`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.removeTokens([tokens[0].id])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.selectedTokens == [tokens[1].id])
    }
}

struct DungeonMoveTokensTests {
    @Test
    func `moveTokens(_:by:) moves tokens by offset`() throws {
        let dungeon = Dungeon()
        let token = try #require(dungeon.addTokens([
            Token(id: UUID(),
                  name: "token",
                  fileWrapper: FileWrapper(regularFileWithContents: Data()),
                  position: CGPoint(x: 10, y: 10)),
        ]).first)

        let movedToken = try #require(dungeon.moveTokens([token.id], by: CGSize(width: 5, height: 5)).first)
        #expect(dungeon.tokens[token.id]?.position == CGPoint(x: 15, y: 15))
        #expect(movedToken.position == dungeon.tokens[token.id]?.position)
    }

    @Test
    func `moveTokens(_:by:) does not update tokens not in dungeon`() {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        dungeon.moveTokens([UUID()], by: CGSize(width: 5, height: 5))
        #expect(!undoManager.canUndo)
    }

    @Test
    func `moveTokens(_:by:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(),
                      name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ]).first)
        }

        dungeon.moveTokens([token.id], by: CGSize(width: 5, height: 5))
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Move")
    }

    @Test
    func `moveTokens(_:by:) undo moves tokens back to original position`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(),
                      name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ]).first)
        }

        dungeon.moveTokens([token.id], by: CGSize(width: 5, height: 5))
        undoManager.undo()
        #expect(dungeon.tokens[token.id]?.position == CGPoint(x: 10, y: 10))
    }

    @Test
    func `moveTokens(_:by:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(),
                      name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ]).first)
        }

        dungeon.moveTokens([token.id], by: CGSize(width: 5, height: 5))
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Move")
    }

    @Test
    func `moveTokens(_:by:) redo moves tokens to offset position`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(),
                      name: "token",
                      fileWrapper: FileWrapper(regularFileWithContents: Data()),
                      position: CGPoint(x: 10, y: 10)),
            ]).first)
        }

        dungeon.moveTokens([token.id], by: CGSize(width: 5, height: 5))
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.tokens[token.id]?.position == CGPoint(x: 15, y: 15))
    }
}

struct DungeonSelectTokensTests {
    @Test
    func `selectTokens(_:) sets selectedTokens`() throws {
        let dungeon = Dungeon()
        let tokens = try dungeon.addTokens([
            Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
        ])

        dungeon.selectTokens([tokens[0].id])
        #expect(dungeon.selectedTokens == [tokens[0].id])
    }

    @Test
    func `selectTokens(_:) does nothing when selection is unchanged`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let token = try undoManager.withoutUndoRegistration {
            try #require(dungeon.addTokens([
                Token(id: UUID(), name: "token", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ]).first)
        }
        try #require(dungeon.selectedTokens == [token.id])

        dungeon.selectTokens([token.id])
        #expect(!undoManager.canUndo)
    }

    @Test
    func `selectTokens(_:) registers undo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.selectTokens([tokens[0].id])
        #expect(undoManager.canUndo)
        #expect(undoManager.undoActionName == "Selection")
    }

    @Test
    func `selectTokens(_:) undo restores previous selectedTokens`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }
        try #require(dungeon.selectedTokens == [tokens[0].id, tokens[1].id])

        dungeon.selectTokens([tokens[0].id])
        undoManager.undo()
        #expect(dungeon.selectedTokens == [tokens[0].id, tokens[1].id])
    }

    @Test
    func `selectTokens(_:) undo registers redo action`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.selectTokens([tokens[0].id])
        undoManager.undo()
        #expect(undoManager.canRedo)
        #expect(undoManager.redoActionName == "Selection")
    }

    @Test
    func `selectTokens(_:) redo restores new selection`() throws {
        let dungeon = Dungeon()
        let undoManager = UndoManager()
        dungeon.undoManager = undoManager

        let tokens = try undoManager.withoutUndoRegistration {
            try dungeon.addTokens([
                Token(id: UUID(), name: "token1", fileWrapper: FileWrapper(regularFileWithContents: Data())),
                Token(id: UUID(), name: "token2", fileWrapper: FileWrapper(regularFileWithContents: Data())),
            ])
        }

        dungeon.selectTokens([tokens[0].id])
        undoManager.undo()
        undoManager.redo()
        #expect(dungeon.selectedTokens == [tokens[0].id])
    }
}
