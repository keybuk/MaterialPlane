//
//  Dungeon+AssetsTests.swift
//  MaterialPlaneTests
//

import CoreGraphics
import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonAssetURLTests {
    @Test
    func `url(for:) returns the source of an unsaved asset`() throws {
        let dungeon = Dungeon()
        let map = try Map(asset: Asset(url: Resource["map-winter-camp-day-23x16", extension: "webp"]))
        let token = try Token(asset: Asset(url: Resource["token-goblin-1024", extension: "webp"]))

        #expect(dungeon.url(for: map) == map.asset.source)
        #expect(dungeon.url(for: token) == token.asset.source)
    }

    @Test
    func `url(for:) returns nil when the file can't be found`() {
        let dungeon = Dungeon()

        #expect(dungeon.url(for: Map(asset: Asset(filename: "missing.webp"))) == nil)
        #expect(dungeon.url(for: Token(asset: Asset(filename: "missing.webp"))) == nil)
        #expect(dungeon.url(for: Token(asset: Asset(filename: "missing.webp",
                                                    source: URL(filePath: "/tmp/missing.webp")))) == nil)
    }

    @Test
    func `url(for:) prefers the source to a file of the same name in the package`() throws {
        let packageURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).dungeon")
        let tokensURL = packageURL.appending(path: Dungeon.Path.tokensDir.rawValue)
        try FileManager.default.createDirectory(at: tokensURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: packageURL) }

        try FileManager.default.copyItem(at: Resource["map-winter-camp-day-23x16", extension: "webp"],
                                         to: tokensURL.appending(path: "token-goblin-1024.webp"))

        let dungeon = Dungeon()
        dungeon.readSourceURL = packageURL

        // The filename of an asset with a source can be out of date, and name a different file in the package.
        let token = try Token(asset: Asset(url: Resource["token-goblin-1024", extension: "webp"]))
        #expect(dungeon.url(for: token) == token.asset.source)
    }

    @Test
    func `url(for:) returns nil without an asset`() {
        let dungeon = Dungeon()

        #expect(dungeon.url(for: Map()) == nil)
        #expect(dungeon.url(for: Token()) == nil)
    }

    @Test
    func `url(for:) finds assets in the package that was read`() throws {
        let packageURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).dungeon")
        let tokensURL = packageURL.appending(path: Dungeon.Path.tokensDir.rawValue)
        try FileManager.default.createDirectory(at: tokensURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: packageURL) }

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"],
                                         to: tokensURL.appending(path: "token.webp"))

        let dungeon = Dungeon()
        dungeon.readSourceURL = packageURL

        let token = Token(asset: Asset(filename: "token.webp"))
        #expect(dungeon.url(for: token)?.filePath == tokensURL.appending(path: "token.webp").filePath)

        // Tokens are looked for in the Tokens directory only.
        #expect(dungeon.url(for: Map(asset: Asset(filename: "token.webp"))) == nil)
    }
}

@MainActor
struct DungeonAssetParkingTests {
    /// Returns a dungeon read from a package containing a map and a token, and the URL of that package.
    private func makeSavedDungeon() async throws -> (Dungeon, URL) {
        let unsavedDungeon = Dungeon()
        unsavedDungeon.maps = try [
            Dungeon.Key(): Map(asset: AssetStaging.stage(copyOf: Resource["map-winter-camp-day-23x16",
                                                                          extension: "webp"])),
        ]
        unsavedDungeon.tokens = try [
            Dungeon.Key(): Token(asset: AssetStaging.stage(copyOf: Resource["token-goblin-1024", extension: "webp"])),
        ]

        let packageURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).dungeon")
        try await Dungeon.write(unsavedDungeon.snapshot(contentType: .dungeon), to: packageURL)

        // Remove the staged files, so the only copies are in the package.
        for asset in unsavedDungeon.maps.values.map(\.asset) + unsavedDungeon.tokens.values.map(\.asset) {
            try FileManager.default.removeItem(at: #require(asset?.source))
        }

        let dungeon = Dungeon()
        try await dungeon.apply(snapshot: Dungeon.contents(of: packageURL), previous: nil)
        return (dungeon, packageURL)
    }

    @Test
    func `removeTokens(_:) stages assets that are only in the package`() async throws {
        let (dungeon, packageURL) = try await makeSavedDungeon()
        defer { try? FileManager.default.removeItem(at: packageURL) }

        let removedTokens = dungeon.removeTokens(dungeon.tokens.keys)

        let source = try #require(removedTokens.first?.asset.source)
        #expect(source.isDescendant(of: AssetStaging.directory))

        // The token can still be found once a save has replaced the package without it.
        try FileManager.default.removeItem(at: packageURL)
        #expect(try dungeon.url(for: #require(removedTokens.first)) == source)
    }

    @Test
    func `removeMaps(_:) stages assets that are only in the package`() async throws {
        let (dungeon, packageURL) = try await makeSavedDungeon()
        defer { try? FileManager.default.removeItem(at: packageURL) }

        let removedMaps = dungeon.removeMaps(dungeon.maps.keys)

        let source = try #require(removedMaps.first?.asset.source)
        #expect(source.isDescendant(of: AssetStaging.directory))

        try FileManager.default.removeItem(at: packageURL)
        #expect(try dungeon.url(for: #require(removedMaps.first)) == source)
    }

    @Test
    func `removeTokens(_:) keeps tokens sharing a file on the same staged copy`() async throws {
        let (dungeon, packageURL) = try await makeSavedDungeon()
        defer { try? FileManager.default.removeItem(at: packageURL) }

        let token = try #require(dungeon.tokens.values.first)
        dungeon.addTokens([token])

        let removedTokens = dungeon.removeTokens(dungeon.tokens.keys)

        #expect(removedTokens.count == 2)
        #expect(removedTokens[0].asset.source != nil)
        #expect(removedTokens[0].asset.source == removedTokens[1].asset.source)
    }

    @Test
    func `removeTokens(_:) leaves assets that have a usable source`() throws {
        let dungeon = Dungeon()
        let asset = try Asset(url: Resource["token-goblin-1024", extension: "webp"])
        dungeon.tokens = [Dungeon.Key(): Token(asset: asset)]

        let removedTokens = dungeon.removeTokens(dungeon.tokens.keys)

        #expect(removedTokens.first?.asset.source == asset.source)
    }
}
