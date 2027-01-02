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
struct DungeonDocumentApplyTests {
    @Test
    func `apply(snapshot:previous:) replaces the dungeon`() async throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(25)
        dungeon.maps = try [
            Dungeon.Key(): Map(asset: .url(URL.resource("map-tax-office-32x18", extension: "png"))),
        ]
        dungeon.tokens = try [
            Dungeon.Key(): Token(asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp"))),
        ]
        dungeon.selection = dungeon.tokens.keys

        let tokens: OrderedDictionary<Dungeon.Key, Token> = [
            Dungeon.Key(): Token(
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: 100, height: 100),
                asset: .filename("token.webp"),
            ),
        ]
        let snapshot = Dungeon.Snapshot(
            gridSize: .square(75),
            cameras: Dungeon.Cameras(player: Camera(position: CGPoint(x: 150, y: 200))),
            tokens: tokens,
            selection: tokens.keys,
            sourceURL: URL.temporaryDirectory.appending(path: "\(UUID().uuidString).dungeon"),
        )

        try await dungeon.apply(snapshot: snapshot, previous: nil)

        #expect(dungeon.readSourceURL == snapshot.sourceURL)
        #expect(dungeon.gridSize == .square(75))
        #expect(dungeon.cameras.dungeonMaster.pendingPosition == .zero)
        #expect(dungeon.cameras.player.pendingPosition == CGPoint(x: 150, y: 200))
        #expect(dungeon.maps == [:])
        #expect(dungeon.tokens == tokens)
        #expect(dungeon.selection == tokens.keys)
    }

    @Test
    func `apply(snapshot:previous:) makes the cameras pending`() async throws {
        let dungeon = Dungeon()
        dungeon.cameras.dungeonMaster.position = CGPoint(x: 10, y: 20)

        let snapshot = Dungeon.Snapshot(
            cameras: Dungeon.Cameras(
                dungeonMaster: Camera(position: CGPoint(x: 150, y: 200), scale: .square(2), rotation: .pi),
                player: Camera(position: CGPoint(x: -50, y: 75), scale: .square(0.5), rotation: -.pi / 2),
            ),
        )

        try await dungeon.apply(snapshot: snapshot, previous: nil)

        #expect(dungeon.cameras.dungeonMaster.pendingPosition == CGPoint(x: 150, y: 200))
        #expect(dungeon.cameras.dungeonMaster.pendingScale == .square(2))
        #expect(dungeon.cameras.dungeonMaster.pendingRotation == .pi)
        #expect(dungeon.cameras.player.pendingPosition == CGPoint(x: -50, y: 75))
        #expect(dungeon.cameras.player.pendingScale == .square(0.5))
        #expect(dungeon.cameras.player.pendingRotation == -.pi / 2)
    }

    @Test
    func `apply(snapshot:previous:) stages assets of the old format`() async throws {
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

        let dungeon = Dungeon()
        try await dungeon.apply(snapshot: Dungeon.Snapshot(contentsOf: package.url), previous: nil)

        // Both files have their original name again, and are kept apart by the quartermaster.
        let mapURL = try #require(dungeon.maps.values[0].asset?.url)
        #expect(mapURL.isDescendant(of: Quartermaster.shared.directory))
        #expect(mapURL.lastPathComponent == "camp.webp")
        #expect(try Data(contentsOf: mapURL) == Data(contentsOf: package.url(.mapsDir, "camp.webp")))

        let tokenURL = try #require(dungeon.tokens.values[0].asset?.url)
        #expect(tokenURL.isDescendant(of: Quartermaster.shared.directory))
        #expect(tokenURL.lastPathComponent == "camp.webp")
        #expect(try Data(contentsOf: tokenURL)
            == Data(contentsOf: package.url(.tokensDir, "1__#$!@%!#__camp.webp")))

        // Saved in the new format, one of them is numbered.
        let newPackage = TemporaryPackage()
        try await dungeon.snapshot(contentType: .dungeon).write(to: newPackage.url)

        let value = try Dungeon.Snapshot(contentsOf: newPackage.url)
        #expect(value.maps.values[0].asset == .filename("camp.webp"))
        #expect(value.tokens.values[0].asset == .filename("camp~2.webp"))
        #expect(!Dungeon.Path.mapsDir.exists(in: newPackage.url))
        #expect(!Dungeon.Path.tokensDir.exists(in: newPackage.url))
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
struct DungeonDocumentSnapshotTests {
    /// Returns an asset for a new file of its own, so that assets with the same filename are different files.
    private func makeAsset(filename: String) throws -> Asset {
        try Quartermaster.shared.stage(
            Data(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")),
            filename: filename,
        )
    }

    @Test
    func `snapshot(contentType:) captures the dungeon and locates assets`() async throws {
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

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(snapshot.sourceURL == nil)
        #expect(snapshot.gridSize == dungeon.gridSize)
        #expect(snapshot.cameras.dungeonMaster == dungeon.cameras.dungeonMaster)
        #expect(snapshot.selection == dungeon.selection)

        // Files keep the names of their originals, and are found where they are.
        #expect(snapshot.maps.keys == dungeon.maps.keys)
        #expect(snapshot.maps.values[0].position == dungeon.maps.values[0].position)
        #expect(snapshot.maps.values[0].asset == .filename("map-tax-office-32x18.png"))

        #expect(snapshot.tokens.keys == dungeon.tokens.keys)
        #expect(snapshot.tokens.values[0].position == dungeon.tokens.values[0].position)
        #expect(snapshot.tokens.values[0].asset == .filename("token-owlbear-sublet-1024.webp"))

        #expect(try snapshot.assetURLs == [
            "map-tax-office-32x18.png": URL.resource("map-tax-office-32x18", extension: "png"),
            "token-owlbear-sublet-1024.webp": URL.resource("token-owlbear-sublet-1024", extension: "webp"),
        ])

        // The dungeon keeps the assets it had.
        #expect(try dungeon.maps.values[0].asset == .url(URL.resource("map-tax-office-32x18", extension: "png")))
        #expect(try dungeon.tokens.values[0].asset == .url(URL.resource(
            "token-owlbear-sublet-1024",
            extension: "webp",
        )))
    }

    @Test
    func `snapshot(contentType:) gives a map and a token with the same name different filenames`() async throws {
        let dungeon = Dungeon()
        dungeon.maps = try [Dungeon.Key(): Map(asset: makeAsset(filename: "Tax Office.webp"))]
        dungeon.tokens = try [Dungeon.Key(): Token(asset: makeAsset(filename: "Tax Office.webp"))]

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(snapshot.maps.values[0].asset == .filename("Tax Office.webp"))
        #expect(snapshot.tokens.values[0].asset == .filename("Tax Office~2.webp"))
    }

    @Test
    func `snapshot(contentType:) keeps a number once the file no longer needs it`() async throws {
        let dungeon = Dungeon()
        let assets = try [makeAsset(filename: "Goblin.webp"), makeAsset(filename: "Goblin.webp")]
        dungeon.tokens = OrderedDictionary(uniqueKeysWithValues: assets.map { (Dungeon.Key(), Token(asset: $0)) })

        var snapshot = try await dungeon.snapshot(contentType: .dungeon)
        #expect(snapshot.tokens.values.map(\.asset) == [.filename("Goblin.webp"), .filename("Goblin~2.webp")])

        // Saving again gives the same filenames.
        snapshot = try await dungeon.snapshot(contentType: .dungeon)
        #expect(snapshot.tokens.values.map(\.asset) == [.filename("Goblin.webp"), .filename("Goblin~2.webp")])

        // Once the first is removed, the second keeps its number rather than being renamed.
        dungeon.removeTokens([dungeon.tokens.keys[0]])
        snapshot = try await dungeon.snapshot(contentType: .dungeon)
        #expect(snapshot.tokens.values.map(\.asset) == [.filename("Goblin~2.webp")])
        #expect(try snapshot.assetURLs == ["Goblin~2.webp": #require(dungeon.tokens.values[0].asset).url])
    }

    @Test
    func `snapshot(contentType:) keeps the filenames of files in the document`() async throws {
        let package = TemporaryPackage()
        let unsavedDungeon = Dungeon()
        unsavedDungeon.tokens = try [Dungeon.Key(): Token(asset: makeAsset(filename: "Goblin.webp"))]
        try await unsavedDungeon.snapshot(contentType: .dungeon).write(to: package.url)

        let dungeon = Dungeon()
        try await dungeon.apply(snapshot: Dungeon.Snapshot(contentsOf: package.url), previous: nil)

        // A different file with the same name, placed ahead of the one that's already saved.
        let asset = try makeAsset(filename: "Goblin.webp")
        dungeon.tokens.updateValue(Token(asset: asset), forKey: Dungeon.Key(), insertingAt: 0)

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(snapshot.tokens.values.map(\.asset) == [.filename("Goblin~2.webp"), .filename("Goblin.webp")])
        #expect(snapshot.assetURLs["Goblin.webp"]?.filePath == package.url(.assetsDir, "Goblin.webp").filePath)

        // The new file is staged again under its number, and the saved one is still a file in the document.
        let numberedAsset = try #require(dungeon.tokens.values[0].asset)
        #expect(numberedAsset != asset)
        #expect(numberedAsset.name == "Goblin~2.webp")
        #expect(snapshot.assetURLs["Goblin~2.webp"] == numberedAsset.url)
        #expect(dungeon.tokens.values[1].asset == .filename("Goblin.webp"))
    }

    @Test
    func `snapshot(contentType:) numbers a file whose number another file has`() async throws {
        let dungeon = Dungeon()
        let assets = try [
            Quartermaster.shared.stage(makeAsset(filename: "Goblin.webp"), filename: "Goblin~2.webp"),
            Quartermaster.shared.stage(makeAsset(filename: "Goblin.webp"), filename: "Goblin~2.webp"),
        ]
        dungeon.tokens = OrderedDictionary(uniqueKeysWithValues: assets.map { (Dungeon.Key(), Token(asset: $0)) })

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(snapshot.tokens.values.map(\.asset) == [.filename("Goblin~2.webp"), .filename("Goblin~3.webp")])
    }

    @Test
    func `snapshot(contentType:) numbers different files with the same name`() async throws {
        let dungeon = Dungeon()
        let assets = try [
            makeAsset(filename: "Goblin.webp"),
            makeAsset(filename: "goblin.webp"),
            makeAsset(filename: "Goblin.webp"),
            makeAsset(filename: "Imp Auditor.webp"),
        ]
        dungeon.tokens = OrderedDictionary(uniqueKeysWithValues: assets.map { (Dungeon.Key(), Token(asset: $0)) })

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        // Numbered in order, ignoring case, and staged again in the dungeon under those names.
        #expect(snapshot.tokens.values.map(\.asset) == [
            .filename("Goblin.webp"),
            .filename("goblin~2.webp"),
            .filename("Goblin~3.webp"),
            .filename("Imp Auditor.webp"),
        ])
        #expect(dungeon.tokens.values.map(\.asset?.name)
            == ["Goblin.webp", "goblin~2.webp", "Goblin~3.webp", "Imp Auditor.webp"])
        #expect(try snapshot.assetURLs == [
            "Goblin.webp": assets[0].url,
            "goblin~2.webp": #require(dungeon.tokens.values[1].asset).url,
            "Goblin~3.webp": #require(dungeon.tokens.values[2].asset).url,
            "Imp Auditor.webp": assets[3].url,
        ])
    }

    @Test
    func `snapshot(contentType:) numbers new files before a file numbered by an earlier save`() async throws {
        let dungeon = Dungeon()
        let numberedAsset = try Quartermaster.shared.stage(
            makeAsset(filename: "Goblin.webp"),
            filename: "Goblin~2.webp",
        )
        dungeon.tokens = try [
            Dungeon.Key(): Token(asset: makeAsset(filename: "Goblin.webp")),
            Dungeon.Key(): Token(asset: makeAsset(filename: "Goblin.webp")),
            Dungeon.Key(): Token(asset: numberedAsset),
        ]

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(snapshot.tokens.values.map(\.asset) == [
            .filename("Goblin.webp"),
            .filename("Goblin~3.webp"),
            .filename("Goblin~2.webp"),
        ])
        #expect(dungeon.tokens.values[2].asset == numberedAsset)
    }

    @Test
    func `snapshot(contentType:) shares a filename between assets for the same file`() async throws {
        let dungeon = Dungeon()
        let url = try URL.resource("token-owlbear-sublet-1024", extension: "webp")
        dungeon.tokens = [
            Dungeon.Key(): Token(position: CGPoint(x: 50, y: 50), asset: .url(url)),
            Dungeon.Key(): Token(position: CGPoint(x: 100, y: 50), asset: .url(url)),
        ]

        let snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(snapshot.tokens.values.map(\.asset)
            == [.filename("token-owlbear-sublet-1024.webp"), .filename("token-owlbear-sublet-1024.webp")])
        #expect(snapshot.assetURLs == ["token-owlbear-sublet-1024.webp": url])
    }

    @Test
    func `snapshot(contentType:) throws when an asset can't be found`() async {
        let dungeon = Dungeon()
        dungeon.tokens = [
            Dungeon.Key(): Token(asset: .filename("missing.webp")),
        ]

        let error = await #expect(throws: CocoaError.self) {
            try await dungeon.snapshot(contentType: .dungeon)
        }
        #expect(error?.code == .fileNoSuchFile)
    }
}
