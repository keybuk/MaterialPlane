//
//  Dungeon+AssetsTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/3/26.
//

import CoreGraphics
import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonAssetDidWriteTests {
    /// Returns an asset for a new file of its own, so that assets with the same filename are different files.
    private func makeAsset(filename: String) throws -> Asset {
        try Quartermaster.shared.stage(
            Data(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")),
            filename: filename,
        )
    }

    @Test
    func `didWrite(assetURLs:) replaces assets with those for the files in the document`() async throws {
        let dungeon = Dungeon()
        dungeon.maps = try [Dungeon.Key(): Map(asset: makeAsset(filename: "Tax Office.webp"))]
        dungeon.tokens = try [
            Dungeon.Key(): Token(asset: makeAsset(filename: "Goblin.webp")),
            Dungeon.Key(): Token(asset: makeAsset(filename: "Goblin.webp")),
        ]

        let package = TemporaryPackage()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)
        try snapshot.write(to: package.url)
        dungeon.readSourceURL = package.url

        dungeon.didWrite(assetURLs: snapshot.assetURLs)

        #expect(dungeon.maps.values.map(\.asset) == [.filename("Tax Office.webp")])
        #expect(dungeon.tokens.values.map(\.asset) == [.filename("Goblin.webp"), .filename("Goblin~2.webp")])
        #expect(dungeon.writtenAssetURLs == [:])
    }

    @Test
    func `didWrite(assetURLs:) leaves assets until the package is in place`() async throws {
        let dungeon = Dungeon()
        let asset = try makeAsset(filename: "Goblin.webp")
        dungeon.tokens = [Dungeon.Key(): Token(asset: asset)]

        let package = TemporaryPackage()
        let snapshot = try await dungeon.snapshot(contentType: .dungeon)
        try snapshot.write(to: package.url)

        dungeon.didWrite(assetURLs: snapshot.assetURLs)
        #expect(dungeon.tokens.values.map(\.asset) == [asset])

        dungeon.readSourceURL = package.url
        dungeon.adoptWrittenAssets()
        #expect(dungeon.tokens.values.map(\.asset) == [.filename("Goblin.webp")])
    }

    @Test
    func `nameAssets() keeps the filename of a file written by an earlier save`() async throws {
        let dungeon = Dungeon()
        dungeon.tokens = try [Dungeon.Key(): Token(asset: makeAsset(filename: "Goblin.webp"))]

        let package = TemporaryPackage()
        var snapshot = try await dungeon.snapshot(contentType: .dungeon)
        try snapshot.write(to: package.url)
        dungeon.didWrite(assetURLs: snapshot.assetURLs)
        dungeon.readSourceURL = package.url

        // A different file with the same name, which is named ahead of the token.
        dungeon.maps = try [Dungeon.Key(): Map(asset: makeAsset(filename: "Goblin.webp"))]

        snapshot = try await dungeon.snapshot(contentType: .dungeon)

        #expect(snapshot.tokens.values.map(\.asset) == [.filename("Goblin.webp")])
        #expect(snapshot.maps.values.map(\.asset) == [.filename("Goblin~2.webp")])
        #expect(dungeon.tokens.values.map(\.asset) == [.filename("Goblin.webp")])
    }

    @Test
    func `snapshot(contentType:) leaves assets when nothing is written`() async throws {
        let dungeon = Dungeon()
        let asset = try makeAsset(filename: "Goblin.webp")
        dungeon.tokens = [Dungeon.Key(): Token(asset: asset)]

        _ = try await dungeon.snapshot(contentType: .dungeon)
        _ = try await dungeon.snapshot(contentType: .dungeon)

        #expect(dungeon.tokens.values.map(\.asset) == [asset])
    }
}

@MainActor
struct DungeonAssetResolveTests {
    @Test
    func `resolve(_:) finds a file in the package that was read`() throws {
        let package = try TemporaryPackage(
            assetFiles: ["token.webp": URL.resource("token-owlbear-sublet-1024", extension: "webp")],
        )

        let dungeon = Dungeon()
        dungeon.readSourceURL = package.url

        let asset = try #require(dungeon.resolve(.filename("token.webp")))
        #expect(asset.url?.filePath == package.url(.assetsDir, "token.webp").filePath)
    }

    @Test
    func `resolve(_:) returns an asset with a URL as it is`() throws {
        let package = try TemporaryPackage(
            assetFiles: ["token-owlbear-sublet-1024.webp": URL.resource("map-tax-office-32x18", extension: "png")],
        )

        let dungeon = Dungeon()
        dungeon.readSourceURL = package.url

        // The file in the package with the same name is a different one.
        let asset = try Asset.url(URL.resource("token-owlbear-sublet-1024", extension: "webp"))
        #expect(dungeon.resolve(asset) == asset)
    }

    @Test
    func `resolve(_:) returns nil when the file can't be found`() throws {
        let dungeon = Dungeon()
        #expect(dungeon.resolve(.filename("missing.webp")) == nil)

        let package = try TemporaryPackage(assetFiles: [:])
        dungeon.readSourceURL = package.url
        #expect(dungeon.resolve(.filename("missing.webp")) == nil)
    }
}

@MainActor
struct DungeonAssetStageTests {
    /// Returns a dungeon read from a package containing a map and a token, and that package.
    private func makeSavedDungeon() throws -> (Dungeon, TemporaryPackage) {
        let package = try TemporaryPackage(
            assetFiles: [
                "map.webp": URL.resource("map-tax-office-32x18", extension: "png"),
                "token~2.webp": URL.resource("token-owlbear-sublet-1024", extension: "webp"),
            ],
        )

        let dungeon = Dungeon()
        dungeon.readSourceURL = package.url
        dungeon.maps = [Dungeon.Key(): Map(asset: .filename("map.webp"))]
        dungeon.tokens = [Dungeon.Key(): Token(asset: .filename("token~2.webp"))]
        return (dungeon, package)
    }

    @Test
    func `removeMaps(_:) stages assets that are in the document`() throws {
        let (dungeon, package) = try makeSavedDungeon()

        let removedMaps = dungeon.removeMaps(dungeon.maps.keys)

        let url = try #require(removedMaps.first?.asset?.url)
        #expect(url.isDescendant(of: Quartermaster.shared.directory))
        #expect(try Data(contentsOf: url) == Data(contentsOf: package.url(.assetsDir, "map.webp")))
    }

    @Test
    func `removeTokens(_:) stages a copy for each token removed separately`() throws {
        let (dungeon, package) = try makeSavedDungeon()

        let token = try #require(dungeon.tokens.values.first)
        dungeon.addTokens([token])

        let removedTokens = dungeon.removeTokens([dungeon.tokens.keys[0]])
        let otherRemovedTokens = dungeon.removeTokens([dungeon.tokens.keys[0]])

        #expect(removedTokens[0].asset != otherRemovedTokens[0].asset)
        #expect(try Data(contentsOf: #require(removedTokens[0].asset?.url))
            == Data(contentsOf: package.url(.assetsDir, "token~2.webp")))
        #expect(try Data(contentsOf: #require(otherRemovedTokens[0].asset?.url))
            == Data(contentsOf: package.url(.assetsDir, "token~2.webp")))
    }

    @Test
    func `removeTokens(_:) leaves assets that have a URL`() throws {
        let dungeon = Dungeon()
        let asset = try Asset.url(URL.resource("token-owlbear-sublet-1024", extension: "webp"))
        dungeon.tokens = [Dungeon.Key(): Token(asset: asset)]

        let removedTokens = dungeon.removeTokens(dungeon.tokens.keys)

        #expect(removedTokens.first?.asset == asset)
    }

    @Test
    func `removeTokens(_:) leaves assets whose file can't be found`() {
        let dungeon = Dungeon()
        dungeon.tokens = [Dungeon.Key(): Token(asset: .filename("missing.webp"))]

        let removedTokens = dungeon.removeTokens(dungeon.tokens.keys)

        #expect(removedTokens.first?.asset == .filename("missing.webp"))
    }

    @Test
    func `removeTokens(_:) stages assets that are in the document without their number`() throws {
        let (dungeon, package) = try makeSavedDungeon()

        let removedTokens = dungeon.removeTokens(dungeon.tokens.keys)

        let url = try #require(removedTokens.first?.asset?.url)
        #expect(url.isDescendant(of: Quartermaster.shared.directory))
        #expect(url.lastPathComponent == "token.webp")
        #expect(try Data(contentsOf: url) == Data(contentsOf: package.url(.assetsDir, "token~2.webp")))
    }
}
