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

/// Dungeon document package in a temporary directory, removed when the test is done with it.
private final class TemporaryPackage {
    let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).dungeon", directoryHint: .isDirectory)

    /// Write a package containing only the parts given.
    init(
        dungeon: Data? = nil,
        maps: Data? = nil,
        mapFiles: [String: URL]? = nil,
        tokens: Data? = nil,
        tokenFiles: [String: URL]? = nil,
    ) throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)

        try dungeon?.write(to: url.appending(path: Dungeon.Path.dungeon.rawValue))
        try maps?.write(to: url.appending(path: Dungeon.Path.maps.rawValue))
        try tokens?.write(to: url.appending(path: Dungeon.Path.tokens.rawValue))

        for (path, files) in [(Dungeon.Path.mapsDir, mapFiles), (Dungeon.Path.tokensDir, tokenFiles)] {
            guard let files else { continue }

            let directoryURL = url.appending(path: path.rawValue, directoryHint: .isDirectory)
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            for (filename, fileURL) in files {
                try fileManager.copyItem(at: fileURL, to: directoryURL.appending(path: filename))
            }
        }
    }

    /// Reserve a URL for a package without writing anything there.
    init() {}

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func url(_ path: Dungeon.Path, _ filename: String? = nil) -> URL {
        let pathURL = url.appending(path: path.rawValue)
        return filename.map { pathURL.appending(path: $0) } ?? pathURL
    }
}

@MainActor
struct DungeonDocumentContentTypeTests {
    @Test
    func `readableContentTypes is the Dungeon file type`() {
        #expect(Dungeon.readableContentTypes == [.dungeon])
    }
}

@MainActor
struct DungeonDocumentContentsTests {
    // There's no way to construct the SwiftUI document configurations, so instead we start tests at the URL of a
    // document package.

    @Test
    func `contents(of:) parses valid document`() throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.camera[.dungeonMaster] = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )

        let maps: OrderedDictionary<Dungeon.Key, Map> = [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                asset: Asset(filename: "map.webp"),
            ),
        ]

        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                asset: Asset(filename: "token.webp"),
            ),
        ]

        dungeon.selection = tokens.keys

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            maps: JSONEncoder().encode(maps),
            mapFiles: ["map.webp": Resource["map-winter-camp-day-23x16", extension: "webp"]],
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: ["token.webp": Resource["token-goblin-1024", extension: "webp"]],
        )

        let value = try Dungeon.contents(of: package.url)

        #expect(value.state.gridSize == dungeon.gridSize)
        #expect(value.state.camera[.dungeonMaster] == dungeon.camera[.dungeonMaster])
        #expect(value.state.selection == dungeon.selection)
        #expect(value.maps == maps)
        #expect(value.tokens == tokens)
        #expect(value.sourceURL == package.url)

        // Assets are found in the package, so have no source of their own.
        #expect(value.maps.values[0].asset.source == nil)
        #expect(value.tokens.values[0].asset.source == nil)
    }

    @Test
    func `contents(of:) parses default document`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            maps: JSONEncoder().encode(maps),
            mapFiles: [:],
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: [:],
        )

        let value = try Dungeon.contents(of: package.url)

        #expect(value.state.gridSize == dungeon.gridSize)
        #expect(value.state.camera[.dungeonMaster] == Camera())
        #expect(value.state.selection == [])
        #expect(value.maps == [:])
        #expect(value.tokens == [:])
    }

    @Test
    func `contents(of:) throws when Dungeon JSON missing`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            maps: JSONEncoder().encode(maps),
            mapFiles: [:],
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: [:],
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.contents(of: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `contents(of:) throws when Maps JSON missing`() throws {
        let dungeon = Dungeon()
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            mapFiles: [:],
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: [:],
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.contents(of: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `contents(of:) throws when Tokens JSON missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            maps: JSONEncoder().encode(maps),
            mapFiles: [:],
            tokenFiles: [:],
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.contents(of: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `contents(of:) throws when Maps directory missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: [:],
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.contents(of: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `contents(of:) throws when Tokens directory missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            maps: JSONEncoder().encode(maps),
            mapFiles: [:],
            tokens: JSONEncoder().encode(tokens),
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.contents(of: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `contents(of:) throws when Map file missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [
            Dungeon.Key(): Map(
                asset: Asset(filename: "map.webp"),
            ),
        ]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            maps: JSONEncoder().encode(maps),
            mapFiles: [:],
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: [:],
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.contents(of: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `contents(of:) throws when Token file missing`() throws {
        let dungeon = Dungeon()
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            Dungeon.Key(): Token(
                asset: Asset(filename: "token.webp"),
            ),
        ]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(dungeon.state),
            maps: JSONEncoder().encode(maps),
            mapFiles: [:],
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: [:],
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.contents(of: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }
}

@MainActor
struct DungeonDocumentApplyTests {
    @Test
    func `apply(snapshot:previous:) replaces the dungeon`() async throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(25)
        dungeon.maps = try [
            Dungeon.Key(): Map(asset: Asset(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(asset: Asset(url: Resource["token-goblin-1024", extension: "webp"])),
        ]
        dungeon.selection = dungeon.tokens.keys

        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                asset: Asset(filename: "token.webp"),
            ),
        ]
        let sourceURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).dungeon")
        let contents = Dungeon.Contents(
            state: Dungeon.State(gridSize: .square(75), selection: tokens.keys),
            maps: [:],
            tokens: tokens,
            sourceURL: sourceURL,
        )

        try await dungeon.apply(snapshot: contents, previous: nil)

        #expect(dungeon.gridSize == .square(75))
        #expect(dungeon.selection == tokens.keys)
        #expect(dungeon.maps == [:])
        #expect(dungeon.tokens == tokens)
        #expect(dungeon.readSourceURL == sourceURL)
    }
}

@MainActor
struct DungeonDocumentSnapshotTests {
    @Test
    func `snapshot(contentType:) encodes Dungeon and locates assets`() async throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.camera[.dungeonMaster] = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        dungeon.maps = try [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                asset: Asset(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
            ),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                asset: Asset(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]
        dungeon.selection = dungeon.tokens.keys

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let decodedDungeon = try JSONDecoder().decode(Dungeon.State.self, from: snapshot.dungeonData)
        #expect(decodedDungeon.gridSize == dungeon.gridSize)
        #expect(decodedDungeon.camera[.dungeonMaster] == dungeon.camera[.dungeonMaster])
        #expect(decodedDungeon.selection == dungeon.selection)

        let decodedMaps = try JSONDecoder().decode(OrderedDictionary<Dungeon.Key, Map>.self, from: snapshot.mapsData)
        #expect(decodedMaps.keys == dungeon.maps.keys)

        #expect(snapshot.mapSources.count == dungeon.maps.count)
        for (key, map) in dungeon.maps {
            // Files keep the names of their originals.
            #expect(map.asset.filename == "map-winter-camp-day-23x16.webp")

            #expect(decodedMaps[key]?.position == map.position)
            #expect(decodedMaps[key]?.asset.filename == map.asset.filename)
            #expect(snapshot.mapSources[map.asset.filename] == map.asset.source)
        }

        let decodedTokens = try JSONDecoder().decode(
            OrderedDictionary<Dungeon.Key, Token>.self,
            from: snapshot.tokensData,
        )
        #expect(decodedTokens.keys == dungeon.tokens.keys)

        #expect(snapshot.tokenSources.count == dungeon.tokens.count)
        for (key, token) in dungeon.tokens {
            #expect(token.asset.filename == "token-goblin-1024.webp")

            #expect(decodedTokens[key]?.position == token.position)
            #expect(decodedTokens[key]?.asset.filename == token.asset.filename)
            #expect(snapshot.tokenSources[token.asset.filename] == token.asset.source)
        }
    }

    @Test
    func `snapshot(contentType:) shares a filename between assets for the same file`() async throws {
        let dungeon = Dungeon()
        let url = try Resource["token-goblin-1024", extension: "webp"]
        dungeon.tokens = [
            Dungeon.Key(): Token(position: CGPoint(x: 50, y: 50), asset: Asset(url: url)),
            Dungeon.Key(): Token(position: CGPoint(x: 100, y: 50), asset: Asset(url: url)),
        ]

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(dungeon.tokens.values.map(\.asset?.filename) == ["token-goblin-1024.webp", "token-goblin-1024.webp"])
        #expect(snapshot.tokenSources == ["token-goblin-1024.webp": url.standardizedFileURL])
    }

    @Test
    func `snapshot(contentType:) numbers different files with the same name`() async throws {
        let dungeon = Dungeon()
        let assets = try [
            AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"], filename: "Goblin.webp"),
            AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"], filename: "goblin.webp"),
            AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"], filename: "Goblin.webp"),
            AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"], filename: "Orc.webp"),
        ]
        dungeon.tokens = OrderedDictionary(uniqueKeysWithValues: assets.map { (Dungeon.Key(), Token(asset: $0)) })

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        // Numbered in order, ignoring case, and updated in the dungeon.
        #expect(dungeon.tokens.values.map(\.asset?.filename)
            == ["Goblin.webp", "goblin~2.webp", "Goblin~3.webp", "Orc.webp"])
        #expect(snapshot.tokenSources == [
            "Goblin.webp": assets[0].source?.standardizedFileURL,
            "goblin~2.webp": assets[1].source?.standardizedFileURL,
            "Goblin~3.webp": assets[2].source?.standardizedFileURL,
            "Orc.webp": assets[3].source?.standardizedFileURL,
        ])

        let decodedTokens = try JSONDecoder().decode(
            OrderedDictionary<Dungeon.Key, Token>.self,
            from: snapshot.tokensData,
        )
        #expect(decodedTokens.values.map(\.asset?.filename) == dungeon.tokens.values.map(\.asset?.filename))
    }

    @Test
    func `snapshot(contentType:) names maps and tokens separately`() async throws {
        let dungeon = Dungeon()
        dungeon.maps = try [
            Dungeon.Key(): Map(asset: AssetStaging.stage(
                copyOf: Resource["map-winter-camp-day-23x16", extension: "webp"],
                filename: "Camp.webp",
            )),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(asset: AssetStaging.stage(
                copyOf: Resource["token-goblin-1024", extension: "webp"],
                filename: "Camp.webp",
            )),
        ]

        _ = try await dungeon.snapshot(contentType: .dungeon)

        #expect(dungeon.maps.values[0].asset.filename == "Camp.webp")
        #expect(dungeon.tokens.values[0].asset.filename == "Camp.webp")
    }

    @Test
    func `snapshot(contentType:) works out numbering again on every save`() async throws {
        let dungeon = Dungeon()
        let assets = try [
            AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"], filename: "Goblin.webp"),
            AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"], filename: "Goblin.webp"),
        ]
        dungeon.tokens = OrderedDictionary(uniqueKeysWithValues: assets.map { (Dungeon.Key(), Token(asset: $0)) })

        _ = try await dungeon.snapshot(contentType: .dungeon)
        #expect(dungeon.tokens.values.map(\.asset?.filename) == ["Goblin.webp", "Goblin~2.webp"])

        // Saving again gives the same filenames.
        _ = try await dungeon.snapshot(contentType: .dungeon)
        #expect(dungeon.tokens.values.map(\.asset?.filename) == ["Goblin.webp", "Goblin~2.webp"])

        // Once the first is removed, the second no longer needs its number.
        dungeon.removeTokens([dungeon.tokens.keys[0]])
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)
        #expect(dungeon.tokens.values.map(\.asset?.filename) == ["Goblin.webp"])
        #expect(snapshot.tokenSources == ["Goblin.webp": assets[1].source?.standardizedFileURL])
    }

    @Test
    func `snapshot(contentType:) throws when an asset can't be found`() async throws {
        let dungeon = Dungeon()
        dungeon.tokens = [
            Dungeon.Key(): Token(asset: Asset(filename: "missing.webp")),
        ]

        let error = await #expect(throws: CocoaError.self) {
            try await dungeon.snapshot(contentType: .dungeon)
        }
        #expect(error?.code == .fileNoSuchFile)
    }
}

@MainActor
struct DungeonDocumentWriteTests {
    /// Returns a dungeon with a map and a token whose assets haven't been saved.
    private func makeDungeon() throws -> Dungeon {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.camera[.dungeonMaster] = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        dungeon.maps = try [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                asset: Asset(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
            ),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                asset: Asset(url: Resource["token-goblin-1024", extension: "webp"]),
            ),
        ]
        dungeon.selection = dungeon.tokens.keys
        return dungeon
    }

    @Test
    func `write(_:to:) creates the complete package`() async throws {
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let package = TemporaryPackage()
        try Dungeon.write(snapshot, to: package.url)

        #expect(try Data(contentsOf: package.url(.dungeon)) == snapshot.dungeonData)
        #expect(try Data(contentsOf: package.url(.maps)) == snapshot.mapsData)
        #expect(try Data(contentsOf: package.url(.tokens)) == snapshot.tokensData)

        let map = dungeon.maps.values[0]
        #expect(try Data(contentsOf: package.url(.mapsDir, map.asset.filename))
            == Data(contentsOf: #require(map.asset.source)))

        let token = dungeon.tokens.values[0]
        #expect(try Data(contentsOf: package.url(.tokensDir, token.asset.filename))
            == Data(contentsOf: #require(token.asset.source)))
    }

    @Test
    func `write(_:to:) creates asset directories for an empty dungeon`() async throws {
        let snapshot = try await Dungeon().snapshot(contentType: .dungeon)

        let package = TemporaryPackage()
        try Dungeon.write(snapshot, to: package.url)

        #expect(try FileManager.default.contentsOfDirectory(atPath: package.url(.mapsDir).filePath).isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: package.url(.tokensDir).filePath).isEmpty)
    }

    @Test
    func `write(_:to:) fills in a directory that already has the folders`() async throws {
        // SwiftUI hands the writer a temporary directory holding only the subdirectories of the previous save.
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let package = try TemporaryPackage(mapFiles: [:], tokenFiles: [:])
        try Dungeon.write(snapshot, to: package.url)

        #expect(FileManager.default.fileExists(
            atPath: package.url(.mapsDir, dungeon.maps.values[0].asset.filename).filePath,
        ))
        #expect(FileManager.default.fileExists(
            atPath: package.url(.tokensDir, dungeon.tokens.values[0].asset.filename).filePath,
        ))
    }

    @Test
    func `write(_:to:) leaves asset files that are already present`() async throws {
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let token = dungeon.tokens.values[0]
        let package = try TemporaryPackage(
            tokenFiles: [token.asset.filename: Resource["map-winter-camp-day-23x16", extension: "webp"]],
        )
        try Dungeon.write(snapshot, to: package.url)

        #expect(try Data(contentsOf: package.url(.tokensDir, token.asset.filename))
            == Data(contentsOf: Resource["map-winter-camp-day-23x16", extension: "webp"]))
    }

    @Test
    func `write(_:to:) can be read by contents(of:)`() async throws {
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let package = TemporaryPackage()
        try Dungeon.write(snapshot, to: package.url)

        let value = Dungeon()
        try await value.apply(snapshot: Dungeon.contents(of: package.url), previous: nil)

        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.camera[.dungeonMaster] == dungeon.camera[.dungeonMaster])
        #expect(value.selection == dungeon.selection)
        #expect(value.maps.keys == dungeon.maps.keys)
        #expect(value.maps.values.map(\.asset?.filename) == dungeon.maps.values.map(\.asset?.filename))
        #expect(value.tokens.keys == dungeon.tokens.keys)
        #expect(value.tokens.values.map(\.asset?.filename) == dungeon.tokens.values.map(\.asset?.filename))

        // Assets are now found in the package that was read.
        let map = try #require(value.maps.values.first)
        #expect(value.url(for: map) == package.url(.mapsDir, map.asset.filename))

        let token = try #require(value.tokens.values.first)
        #expect(value.url(for: token) == package.url(.tokensDir, token.asset.filename))
    }

    @Test
    func `write(_:to:) copies assets from the package that was read`() async throws {
        // Saving an opened document writes a new package, so unchanged assets come from the old one.
        let snapshot = try await makeDungeon().snapshot(contentType: .dungeon)
        let package = TemporaryPackage()
        try Dungeon.write(snapshot, to: package.url)

        let dungeon = Dungeon()
        try await dungeon.apply(snapshot: Dungeon.contents(of: package.url), previous: nil)

        let newPackage = TemporaryPackage()
        try await Dungeon.write(dungeon.snapshot(contentType: .dungeon), to: newPackage.url)

        let value = try Dungeon.contents(of: newPackage.url)
        #expect(value.maps == dungeon.maps)
        #expect(value.tokens == dungeon.tokens)
    }

    @Test
    func `snapshot(contentType:) stages a saved asset that changes filename`() async throws {
        // Two different files with the same name, saved, so that the second is numbered.
        let unsavedDungeon = Dungeon()
        let assets = try [
            AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"], filename: "Goblin.webp"),
            AssetStaging.stage(copyOf: Resource["map-winter-camp-day-23x16", extension: "webp"],
                               filename: "Goblin.webp"),
        ]
        unsavedDungeon.tokens = OrderedDictionary(
            uniqueKeysWithValues: assets.map { (Dungeon.Key(), Token(asset: $0)) },
        )

        let package = TemporaryPackage()
        try await Dungeon.write(unsavedDungeon.snapshot(contentType: .dungeon), to: package.url)

        let dungeon = Dungeon()
        try await dungeon.apply(snapshot: Dungeon.contents(of: package.url), previous: nil)
        #expect(dungeon.tokens.values.map(\.asset?.filename) == ["Goblin.webp", "Goblin~2.webp"])

        // Removing the first means the second is renamed by the next save.
        dungeon.removeTokens([dungeon.tokens.keys[0]])
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let token = try #require(dungeon.tokens.values.first)
        #expect(token.asset.filename == "Goblin.webp")
        #expect(snapshot.tokenSources == ["Goblin.webp": package.url(.tokensDir, "Goblin~2.webp").standardizedFileURL])

        // The old package still has the first token's file under that name, so the renamed asset mustn't be looked
        // for there. It has a staged copy of its own file to use instead.
        let source = try #require(token.asset.source)
        #expect(source.isDescendant(of: AssetStaging.directory))
        #expect(dungeon.url(for: token) == source)
        #expect(try Data(contentsOf: source)
            == Data(contentsOf: Resource["map-winter-camp-day-23x16", extension: "webp"]))

        // And the new package has the right file under the new name.
        let newPackage = TemporaryPackage()
        try Dungeon.write(snapshot, to: newPackage.url)
        #expect(try Data(contentsOf: newPackage.url(.tokensDir, "Goblin.webp"))
            == Data(contentsOf: Resource["map-winter-camp-day-23x16", extension: "webp"]))
        #expect(!FileManager.default.fileExists(atPath: newPackage.url(.tokensDir, "Goblin~2.webp").filePath))
    }
}
