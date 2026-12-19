//
//  Dungeon+DocumentTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/3/26.
//

import CoreGraphics
import Foundation
import OrderedCollections
import SwiftUI
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

@MainActor
struct DungeonDocumentContentTypeTests {
    @Test
    func `readableContentTypes is the Dungeon file type`() {
        #expect(Dungeon.readableContentTypes == [.dungeon])
    }
}

@MainActor
struct DungeonDocumentInitTests {
    // There's no way to construct a SwiftUI FileDocumentReadConfiguration, so instead we start tests at the file
    // wrapper.

    @Test
    func `init(fileWrapper:) parses valid document`() throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.cameras.dungeonMaster = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )

        let maps: OrderedDictionary<Dungeon.Key, Map> = try [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
            ),
        ]

        let mapsFileWrappers = FileWrapper(directoryWithFileWrappers: [:])
        for map in maps.values {
            mapsFileWrappers.addFileWrapper(map.fileWrapper)
        }

        let tokens: OrderedDictionary<Dungeon.Key, Token> = try [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]

        let tokensFileWrappers = FileWrapper(directoryWithFileWrappers: [:])
        for token in tokens.values {
            tokensFileWrappers.addFileWrapper(token.fileWrapper)
        }

        dungeon.selection = tokens.keys

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.cameras.rawValue: FileWrapper(
                regularFileWithContents: JSONEncoder().encode(dungeon.cameras),
            ),
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: mapsFileWrappers,
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: tokensFileWrappers,
        ])

        let value = try Dungeon(fileWrapper: fileWrapper)

        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.cameras.dungeonMaster == dungeon.cameras.dungeonMaster)
        #expect(value.selection == dungeon.selection)
        #expect(value.maps == maps)
        #expect(value.tokens == tokens)
    }

    @Test
    func `init(fileWrapper:) parses default document`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let value = try Dungeon(fileWrapper: fileWrapper)

        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.cameras.dungeonMaster == Camera())
        #expect(value.selection == [])
        #expect(value.maps == [:])
        #expect(value.tokens == [:])
    }

    @Test
    func `init(fileWrapper:) parses cameras of the old format`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]
        let json = """
        {
            "gridSize": [ 100, 100 ],
            "camera": {
                "dungeonMaster": {
                    "position": [ 50, 100 ],
                    "scale": [ 2, 2 ],
                    "rotation": 0
                },
                "player": {
                    "position": [ 150, 200 ],
                    "scale": [ 3, 3 ],
                    "rotation": 0
                }
            },
            "selection": []
        }
        """

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: #require(json.data(using: .utf8))),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let value = try Dungeon(fileWrapper: fileWrapper)

        #expect(value.cameras.dungeonMaster == Camera(position: CGPoint(x: 50, y: 100), scale: .square(2)))
        #expect(value.cameras.player == Camera(position: CGPoint(x: 150, y: 200), scale: .square(3)))
    }

    @Test
    func `init(fileWrapper:) throws when Cameras JSON is corrupt`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.cameras.rawValue: FileWrapper(regularFileWithContents: Data("{".utf8)),
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(Dungeon())),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        #expect(throws: DecodingError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
    }

    @Test
    func `init(fileWrapper:) throws when Dungeon JSON missing`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let error = #expect(throws: CocoaError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(fileWrapper:) throws when Maps JSON missing`() throws {
        let dungeon = Dungeon()
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let error = #expect(throws: CocoaError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(fileWrapper:) throws when Tokens JSON missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let error = #expect(throws: CocoaError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(fileWrapper:) throws when Maps directory missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let error = #expect(throws: CocoaError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(fileWrapper:) throws when Tokens directory missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
        ])

        let error = #expect(throws: CocoaError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(fileWrapper:) throws when Map file wrapper missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = try [
            Dungeon.Key(): Map(
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
            ),
        ]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let error = #expect(throws: CocoaError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(fileWrapper:) throws when Token file wrapper missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = try [
            Dungeon.Key(): Token(
                fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]

        let fileWrapper = try FileWrapper(directoryWithFileWrappers: [
            Dungeon.Path.dungeon.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(dungeon)),
            Dungeon.Path.maps.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(maps)),
            Dungeon.Path.mapsDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
            Dungeon.Path.tokens.rawValue: FileWrapper(regularFileWithContents: JSONEncoder().encode(tokens)),
            Dungeon.Path.tokensDir.rawValue: FileWrapper(directoryWithFileWrappers: [:]),
        ])

        let error = #expect(throws: CocoaError.self) {
            try Dungeon(fileWrapper: fileWrapper)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }
}

@MainActor
struct DungeonDocumentSnapshotTests {
    @Test
    func `snapshot(contentType:) encodes Dungeon and collates FileWrappers`() throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.cameras.dungeonMaster = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        dungeon.maps = try [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
            ),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]
        dungeon.selection = dungeon.tokens.keys

        let snapshot = try dungeon.snapshot(contentType: .dungeon)

        let decodedCameras = try JSONDecoder().decode(Dungeon.Cameras.self, from: snapshot.camerasData)
        #expect(decodedCameras.dungeonMaster == dungeon.cameras.dungeonMaster)
        #expect(decodedCameras.player == dungeon.cameras.player)

        let decodedDungeon = try JSONDecoder().decode(Dungeon.self, from: snapshot.dungeonData)
        #expect(decodedDungeon.gridSize == dungeon.gridSize)
        #expect(decodedDungeon.selection == dungeon.selection)

        let decodedMaps = try JSONDecoder().decode(OrderedDictionary<Dungeon.Key, Map>.self, from: snapshot.mapsData)
        #expect(decodedMaps.keys == dungeon.maps.keys)

        #expect(snapshot.assetsFileWrapper.isDirectory)

        for (key, map) in dungeon.maps {
            // The Map FileWrapper filename should have been updated.
            let filename = try #require(map.fileWrapper.filename)

            #expect(decodedMaps[key] != nil)
            #expect(decodedMaps[key]?.position == map.position)
            #expect(decodedMaps[key]?.fileWrapper.filename == filename)

            #expect(snapshot.assetsFileWrapper.fileWrappers?[filename] === map.fileWrapper)
        }

        let decodedTokens = try JSONDecoder().decode(
            OrderedDictionary<Dungeon.Key, Token>.self,
            from: snapshot.tokensData,
        )
        #expect(decodedTokens.keys == dungeon.tokens.keys)

        for (key, token) in dungeon.tokens {
            // The Token FileWrapper filename should have been updated.
            let filename = try #require(token.fileWrapper.filename)

            #expect(decodedTokens[key] != nil)
            #expect(decodedTokens[key]?.position == token.position)
            #expect(decodedTokens[key]?.fileWrapper.filename == filename)

            #expect(snapshot.assetsFileWrapper.fileWrappers?[filename] === token.fileWrapper)
        }
    }

    @Test
    func `snapshot(contentType:) gives a map and a token with the same name different filenames`() throws {
        let dungeon = Dungeon()
        dungeon.maps = try [
            Dungeon.Key(): Map(
                fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(
                fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]

        let snapshot = try dungeon.snapshot(contentType: .dungeon)

        let mapFilename = try #require(dungeon.maps.values[0].fileWrapper.filename)
        let tokenFilename = try #require(dungeon.tokens.values[0].fileWrapper.filename)
        #expect(mapFilename != tokenFilename)
        #expect(snapshot.assetsFileWrapper.fileWrappers?[mapFilename] === dungeon.maps.values[0].fileWrapper)
        #expect(snapshot.assetsFileWrapper.fileWrappers?[tokenFilename] === dungeon.tokens.values[0].fileWrapper)
    }
}

@MainActor
struct DungeonDocumentFileWrapperTests {
    @Test
    func `fileWrapper(snapshot:existingFile:) returns directory with expected keys and types`() throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.cameras.dungeonMaster = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        dungeon.maps = try [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
            ),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]
        dungeon.selection = dungeon.tokens.keys

        let snapshot = try dungeon.snapshot(contentType: .dungeon)
        let fileWrapper = try dungeon.fileWrapper(snapshot: snapshot, existingFile: nil)

        #expect(fileWrapper.isDirectory)
        let fileWrappers = try #require(fileWrapper.fileWrappers)

        let assetsFileWrappers = try #require(fileWrappers[Dungeon.Path.assetsDir.rawValue]?.fileWrappers)
        try #expect(assetsFileWrappers[#require(dungeon.maps.values[0].fileWrapper.filename)] != nil)
        try #expect(assetsFileWrappers[#require(dungeon.tokens.values[0].fileWrapper.filename)] != nil)

        #expect(fileWrappers[Dungeon.Path.cameras.rawValue]?.isRegularFile == true)
        #expect(fileWrappers[Dungeon.Path.cameras.rawValue]?.regularFileContents?.isEmpty == false)

        #expect(fileWrappers[Dungeon.Path.dungeon.rawValue]?.isRegularFile == true)
        #expect(fileWrappers[Dungeon.Path.dungeon.rawValue]?.regularFileContents?.isEmpty == false)

        #expect(fileWrappers[Dungeon.Path.maps.rawValue]?.isRegularFile == true)
        #expect(fileWrappers[Dungeon.Path.maps.rawValue]?.regularFileContents?.isEmpty == false)

        #expect(fileWrappers[Dungeon.Path.mapsDir.rawValue] == nil)

        #expect(fileWrappers[Dungeon.Path.tokens.rawValue]?.isRegularFile == true)
        #expect(fileWrappers[Dungeon.Path.tokens.rawValue]?.regularFileContents?.isEmpty == false)

        #expect(fileWrappers[Dungeon.Path.tokensDir.rawValue] == nil)
    }

    @Test
    func `fileWrapper(snapshot:existingFile:) can be parsed by init(fileWrapper:)`() throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.cameras.dungeonMaster = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        dungeon.maps = try [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
            ),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]
        dungeon.selection = dungeon.tokens.keys

        let snapshot = try dungeon.snapshot(contentType: .dungeon)
        let fileWrapper = try dungeon.fileWrapper(snapshot: snapshot, existingFile: nil)

        let value = try Dungeon(fileWrapper: fileWrapper)

        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.cameras.dungeonMaster == dungeon.cameras.dungeonMaster)
        #expect(value.selection == dungeon.selection)

        #expect(value.maps.keys == dungeon.maps.keys)
        let map = try #require(value.maps[dungeon.maps.keys[0]])
        #expect(map.position == map.position)
        #expect(map.rotation == map.rotation)
        #expect(map.fileWrapper.regularFileContents == dungeon.maps.values[0].fileWrapper.regularFileContents)
        #expect(map.fileWrapper.filename == dungeon.maps.values[0].fileWrapper.filename)
        #expect(map.fileWrapper.preferredFilename == dungeon.maps.values[0].fileWrapper.preferredFilename)

        #expect(value.tokens.keys == dungeon.tokens.keys)
        let token = try #require(value.tokens[dungeon.tokens.keys[0]])
        #expect(token.position == token.position)
        #expect(token.size == token.size)
        #expect(token.fileWrapper.regularFileContents == dungeon.tokens.values[0].fileWrapper.regularFileContents)
        #expect(token.fileWrapper.filename == dungeon.tokens.values[0].fileWrapper.filename)
        #expect(token.fileWrapper.preferredFilename == dungeon.tokens.values[0].fileWrapper.preferredFilename)
    }
}
