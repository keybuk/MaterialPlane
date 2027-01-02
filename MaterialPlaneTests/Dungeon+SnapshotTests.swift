//
//  Dungeon+SnapshotTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/18/26.
//

import CoreGraphics
import FifthEdition
import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

struct DungeonSnapshotCodableTests {
    @Test
    func `init(from:)`() throws {
        let keys: OrderedSet<Dungeon.Key> = [Dungeon.Key(), Dungeon.Key()]
        let json = """
        {
            "gridSize": [ 100, 100 ],
            "selection": [
                "\(keys[0].uuidString)",
                "\(keys[1].uuidString)"
            ]
        }
        """

        let value = try JSONDecoder().decode(Dungeon.Snapshot.self, from: #require(json.data(using: .utf8)))

        #expect(value.gridSize == .square(100))
        #expect(value.selection == keys)

        // The cameras, maps and tokens aren't part of the JSON.
        #expect(value.sourceURL == nil)
        #expect(value.cameras.dungeonMaster == Camera())
        #expect(value.cameras.player == Camera())
        #expect(value.maps == [:])
        #expect(value.tokens == [:])
    }

    @Test
    func `init(from:) decodes cameras of the old format`() throws {
        let keys: OrderedSet<Dungeon.Key> = [Dungeon.Key(), Dungeon.Key()]
        let json = """
        {
            "gridSize": [ 100, 100 ],
            "camera": {
                "dungeonMaster": {
                    "position": [ 50, 100 ],
                    "scale": [ 2, 2 ],
                    "rotation": \(CGFloat.pi / 2)
                },
                "player": {
                    "position": [ 150, 200 ],
                    "scale": [ 3, 3 ],
                    "rotation": \(CGFloat.pi / 3)
                }
            },
            "selection": [
                "\(keys[0].uuidString)",
                "\(keys[1].uuidString)"
            ]
        }
        """

        let value = try JSONDecoder().decode(Dungeon.Snapshot.self, from: #require(json.data(using: .utf8)))

        #expect(value.gridSize == .square(100))
        #expect(value.selection == keys)
        #expect(value.cameras.dungeonMaster == Camera(
            position: CGPoint(x: 50, y: 100),
            scale: .square(2),
            rotation: .pi / 2,
        ))
        #expect(value.cameras.player == Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        ))

        // The maps and tokens aren't part of the JSON.
        #expect(value.sourceURL == nil)
        #expect(value.maps == [:])
        #expect(value.tokens == [:])
    }

    @Test
    func `encode(to:) decodes as expected`() throws {
        let snapshot = Dungeon.Snapshot(
            gridSize: .square(75),
            cameras: Dungeon.Cameras(
                dungeonMaster: Camera(
                    position: CGPoint(x: 50, y: 100),
                    scale: .square(2),
                    rotation: .pi / 2,
                ),
                player: Camera(
                    position: CGPoint(x: 150, y: 200),
                    scale: .square(3),
                    rotation: .pi / 3,
                ),
            ),
            selection: [UUID(), UUID()],
        )

        let data = try JSONEncoder().encode(snapshot)
        let value = try JSONDecoder().decode(Dungeon.Snapshot.self, from: data)

        #expect(value.gridSize == snapshot.gridSize)
        #expect(value.selection == snapshot.selection)

        // The cameras are saved in a file of their own.
        #expect(value.cameras.dungeonMaster == Camera())
        #expect(value.cameras.player == Camera())
    }

    @Test
    func `encode(to:) encodes only the values of the Dungeon JSON`() throws {
        let snapshot = Dungeon.Snapshot(
            maps: [Dungeon.Key(): Map(asset: .filename("map.webp"))],
            tokens: [Dungeon.Key(): Token(asset: .filename("token.webp"))],
            sourceURL: URL.temporaryDirectory,
        )

        let data = try JSONEncoder().encode(snapshot)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(Set(jsonSerialization.keys) == ["gridSize", "selection"])
    }
}

@MainActor
struct DungeonSnapshotInitTests {
    // There's no way to construct the SwiftUI document configurations, so instead we start tests at the URL of a
    // document package.

    @Test
    func `init(contentsOf:) parses default document`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
        )

        let value = try Dungeon.Snapshot(contentsOf: package.url)

        #expect(value.sourceURL == package.url)
        #expect(value.gridSize == .square(50))
        #expect(value.cameras.dungeonMaster == Camera())
        #expect(value.cameras.player == Camera())
        #expect(value.maps == [:])
        #expect(value.tokens == [:])
        #expect(value.selection == [])
    }

    @Test
    func `init(contentsOf:) parses valid document`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                asset: .filename("map.png"),
            ),
        ]

        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                asset: .filename("token.webp"),
            ),
        ]

        let snapshot = Dungeon.Snapshot(
            gridSize: .square(75),
            cameras: Dungeon.Cameras(dungeonMaster: Camera(position: CGPoint(x: 10, y: 20), scale: .square(2))),
            selection: tokens.keys,
        )

        let package = try TemporaryPackage(
            assetFiles: [
                "map.png": URL.resource("map-tax-office-32x18", extension: "png"),
                "token.webp": URL.resource("token-owlbear-sublet-1024", extension: "webp"),
            ],
            cameras: JSONEncoder().encode(snapshot.cameras),
            dungeon: JSONEncoder().encode(snapshot),
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
        )

        let value = try Dungeon.Snapshot(contentsOf: package.url)

        #expect(value.sourceURL == package.url)
        #expect(value.gridSize == snapshot.gridSize)
        #expect(value.cameras.dungeonMaster == snapshot.cameras.dungeonMaster)
        #expect(value.maps == maps)
        #expect(value.tokens == tokens)
        #expect(value.selection == snapshot.selection)
        #expect(value.assetURLs == [:])
    }

    @Test
    func `init(contentsOf:) parses the tax office encounter`() throws {
        // CI doesn't copy a package into the test bundle whole, so it's read from beside the tests, as snapshots are.
        let url = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .appending(path: "Resources/Tax Office.dungeon", directoryHint: .isDirectory)

        let value = try Dungeon.Snapshot(contentsOf: url)

        #expect(value.gridSize == .square(50))
        #expect(value.maps.values.map(\.asset) == [.filename("Tax Office.png")])
        #expect(value.maps.values.map(\.grid) == [CGRect(x: 0, y: 0, width: 50, height: 50)])
        #expect(value.tokens.values.map(\.creature?.name) == [
            nil,
            nil,
            nil,
            "Goblin Bailiff",
            "Goblin Bailiff",
            "Goblin Bailiff Boss",
            "Imp Auditor",
            "Gelatinous Lodger",
            "Lich Assessor",
            "Owlbear Sublet",
        ])
    }

    @Test
    func `init(contentsOf:modelContainer:) replaces creatures that can't be decoded`() async throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let key = Dungeon.Key()
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            key: Token(creature: Creature(name: "Goblin Bailiff", source: "XMF"), asset: .filename("token.webp")),
        ]

        // Give the creature an action with the empty entry that older versions of FifthEdition saved.
        let tokensJSON = try String(decoding: JSONEncoder().encode(tokens), as: UTF8.self)
            .replacing(#""source":"XMF""#, with: #""source":"XMF","action":[{"name":"Clipboard","entries":[{}]}]"#)

        let package = try TemporaryPackage(
            assetFiles: ["token.webp": URL.resource("token-owlbear-sublet-1024", extension: "webp")],
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            maps: JSONEncoder().encode(maps),
            tokens: Data(tokensJSON.utf8),
        )

        let value = try await Dungeon.Snapshot(
            contentsOf: package.url,
            modelContainer: PreviewLibrary.makeSharedContext(),
        )

        #expect(value.tokens[key]?.creature == Creature.preview("Goblin Bailiff", source: "XMF"))
    }

    @Test
    func `init(contentsOf:) parses assets of the old format`() throws {
        // FileWrapper numbered the token, since its directory already had a file with that name.
        let maps: OrderedDictionary<Dungeon.Key, Map> = [
            Dungeon.Key(): Map(asset: .filename("camp.webp")),
        ]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            Dungeon.Key(): Token(asset: .filename("1__#$!@%!#__camp.webp")),
        ]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            maps: JSONEncoder().encode(maps),
            mapFiles: ["camp.webp": URL.resource("map-tax-office-32x18", extension: "png")],
            tokens: JSONEncoder().encode(tokens),
            tokenFiles: ["1__#$!@%!#__camp.webp": URL.resource("token-owlbear-sublet-1024", extension: "webp")],
        )

        let value = try Dungeon.Snapshot(contentsOf: package.url)

        #expect(try #require(value.maps.values[0].asset).url?.filePath == package.url(.mapsDir, "camp.webp").filePath)
        #expect(try #require(value.tokens.values[0].asset).url?.filePath
            == package.url(.tokensDir, "1__#$!@%!#__camp.webp").filePath)
    }

    @Test
    func `init(contentsOf:) parses cameras of the old format`() throws {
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

        let package = try TemporaryPackage(
            dungeon: #require(json.data(using: .utf8)),
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
        )

        let value = try Dungeon.Snapshot(contentsOf: package.url)

        #expect(value.cameras.dungeonMaster == Camera(position: CGPoint(x: 50, y: 100), scale: .square(2)))
        #expect(value.cameras.player == Camera(position: CGPoint(x: 150, y: 200), scale: .square(3)))
    }

    @Test
    func `init(contentsOf:) throws when Cameras JSON is corrupt`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            cameras: Data("{".utf8),
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
        )

        #expect(throws: DecodingError.self) {
            try Dungeon.Snapshot(contentsOf: package.url)
        }
    }

    @Test
    func `init(contentsOf:) throws when Dungeon JSON missing`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.Snapshot(contentsOf: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(contentsOf:) throws when Maps JSON missing`() throws {
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            tokens: JSONEncoder().encode(tokens),
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.Snapshot(contentsOf: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(contentsOf:) throws when Tokens JSON missing`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]

        let package = try TemporaryPackage(
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            maps: JSONEncoder().encode(maps),
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.Snapshot(contentsOf: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(contentsOf:) throws when Map file missing`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [
            Dungeon.Key(): Map(
                asset: .filename("map.webp"),
            ),
        ]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [:]

        let package = try TemporaryPackage(
            assetFiles: [:],
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.Snapshot(contentsOf: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }

    @Test
    func `init(contentsOf:) throws when Token file missing`() throws {
        let maps: OrderedDictionary<Dungeon.Key, Map> = [:]
        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            Dungeon.Key(): Token(
                asset: .filename("token.webp"),
            ),
        ]

        let package = try TemporaryPackage(
            assetFiles: [:],
            dungeon: JSONEncoder().encode(Dungeon.Snapshot()),
            maps: JSONEncoder().encode(maps),
            tokens: JSONEncoder().encode(tokens),
        )

        let error = #expect(throws: CocoaError.self) {
            try Dungeon.Snapshot(contentsOf: package.url)
        }
        #expect(error?.code == .fileReadCorruptFile)
    }
}

@MainActor
struct DungeonSnapshotWriteTests {
    /// Returns a dungeon with a map and a token whose assets haven't been saved.
    private func makeDungeon() throws -> Dungeon {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.cameras.dungeonMaster = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        dungeon.maps = try [
            Dungeon.Key(): Map(
                position: CGPoint(x: 100, y: 200),
                asset: .url(URL.resource("map-tax-office-32x18", extension: "png")),
            ),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
            ),
        ]
        dungeon.selection = dungeon.tokens.keys
        return dungeon
    }

    @Test
    func `write(to:) creates the complete package`() async throws {
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let package = TemporaryPackage()
        try snapshot.write(to: package.url)

        let value = try Dungeon.Snapshot(contentsOf: package.url)
        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.cameras.dungeonMaster == dungeon.cameras.dungeonMaster)
        #expect(value.maps.keys == dungeon.maps.keys)
        #expect(value.tokens.keys == dungeon.tokens.keys)
        #expect(value.selection == dungeon.selection)

        let map = dungeon.maps.values[0]
        #expect(try Data(contentsOf: package.url(.assetsDir, #require(map.asset).name))
            == Data(contentsOf: #require(map.asset?.url)))

        let token = dungeon.tokens.values[0]
        #expect(try Data(contentsOf: package.url(.assetsDir, #require(token.asset).name))
            == Data(contentsOf: #require(token.asset?.url)))
    }

    @Test
    func `write(to:) writes cameras to their own file`() async throws {
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let package = TemporaryPackage()
        try snapshot.write(to: package.url)

        let cameras = try JSONDecoder().decode(Dungeon.Cameras.self, from: Data(contentsOf: package.url(.cameras)))
        #expect(cameras.dungeonMaster == dungeon.cameras.dungeonMaster)
        #expect(cameras.player == dungeon.cameras.player)

        let data = try Data(contentsOf: package.url(.dungeon))
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(jsonSerialization["camera"] == nil)
    }

    @Test
    func `write(to:) creates the assets directory for an empty dungeon`() async throws {
        let snapshot = try await Dungeon().snapshot(contentType: .dungeon)

        let package = TemporaryPackage()
        try snapshot.write(to: package.url)

        #expect(try FileManager.default.contentsOfDirectory(atPath: package.url(.assetsDir).filePath).isEmpty)
    }

    @Test
    func `write(to:) fills in a directory that already has the folder`() async throws {
        // SwiftUI hands the writer a temporary directory holding only the subdirectory of the previous save.
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let package = try TemporaryPackage(assetFiles: [:])
        try snapshot.write(to: package.url)

        #expect(try FileManager.default.fileExists(
            atPath: package.url(.assetsDir, #require(dungeon.maps.values[0].asset).name).filePath,
        ))
        #expect(try FileManager.default.fileExists(
            atPath: package.url(.assetsDir, #require(dungeon.tokens.values[0].asset).name).filePath,
        ))
    }

    @Test
    func `write(to:) leaves asset files that are already present`() async throws {
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let token = dungeon.tokens.values[0]
        let package = try TemporaryPackage(
            assetFiles: [#require(token.asset).name: URL.resource("map-tax-office-32x18", extension: "png")],
        )
        try snapshot.write(to: package.url)

        #expect(try Data(contentsOf: package.url(.assetsDir, #require(token.asset).name))
            == Data(contentsOf: URL.resource("map-tax-office-32x18", extension: "png")))
    }

    @Test
    func `write(to:) can be read by init(contentsOf:)`() async throws {
        let dungeon = try makeDungeon()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        let package = TemporaryPackage()
        try snapshot.write(to: package.url)

        let value = Dungeon()
        try await value.apply(snapshot: Dungeon.Snapshot(contentsOf: package.url), previous: nil)

        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.cameras.dungeonMaster.pendingPosition == dungeon.cameras.dungeonMaster.position)
        #expect(value.cameras.dungeonMaster.pendingScale == dungeon.cameras.dungeonMaster.scale)
        #expect(value.cameras.dungeonMaster.pendingRotation == dungeon.cameras.dungeonMaster.rotation)
        #expect(value.selection == dungeon.selection)
        #expect(value.maps.keys == dungeon.maps.keys)
        #expect(value.maps.values.map(\.asset?.name) == dungeon.maps.values.map(\.asset?.name))
        #expect(value.tokens.keys == dungeon.tokens.keys)
        #expect(value.tokens.values.map(\.asset?.name) == dungeon.tokens.values.map(\.asset?.name))

        // Assets are now found in the package that was read.
        let map = try #require(value.maps.values.first)
        let mapAsset = try #require(map.asset)
        #expect(value.resolve(mapAsset)?.url?.filePath == package.url(.assetsDir, mapAsset.name).filePath)

        let token = try #require(value.tokens.values.first)
        let tokenAsset = try #require(token.asset)
        #expect(value.resolve(tokenAsset)?.url?.filePath == package.url(.assetsDir, tokenAsset.name).filePath)
    }

    @Test
    func `write(to:) copies assets from the package that was read`() async throws {
        // Saving an opened document writes a new package, so unchanged assets come from the old one.
        let snapshot = try await makeDungeon().snapshot(contentType: .dungeon)
        let package = TemporaryPackage()
        try snapshot.write(to: package.url)

        let dungeon = Dungeon()
        try await dungeon.apply(snapshot: Dungeon.Snapshot(contentsOf: package.url), previous: nil)

        let newPackage = TemporaryPackage()
        try await dungeon.snapshot(contentType: .dungeon).write(to: newPackage.url)

        let value = try Dungeon.Snapshot(contentsOf: newPackage.url)
        #expect(value.maps == dungeon.maps)
        #expect(value.tokens == dungeon.tokens)
    }

    @Test
    func `write(to:) throws when the file of an asset is missing`() {
        let snapshot = Dungeon.Snapshot(
            tokens: [Dungeon.Key(): Token(asset: .filename("missing.webp"))],
            assetURLs: ["missing.webp": URL.temporaryDirectory.appending(path: "\(UUID().uuidString).webp")],
        )

        let package = TemporaryPackage()
        let error = #expect(throws: CocoaError.self) {
            try snapshot.write(to: package.url)
        }
        #expect(error?.code == .fileReadNoSuchFile)
    }
}
