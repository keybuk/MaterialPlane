//
//  Token+CreatureTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

@MainActor
struct TokenForCreatureTests {
    @Test
    func `init(forCreature:) sets creature`() {
        let creature = Creature(
            name: "Goblin Bailiff",
            source: "TEST",
        )
        let token = Token(forCreature: creature)
        #expect(token.creature == creature)
    }

    @Test
    func `init(forCreature:) stages creature token image`() throws {
        // Tests run in parallel, so use a unique source here otherwise the token existing changes other tests.
        let creature = Creature(
            name: "Goblin Bailiff",
            source: UUID().uuidString,
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        try FileManager.default.copyItem(at: URL.resource("token-owlbear-sublet-1024", extension: "webp"), to: tokenURL)

        let token = Token(forCreature: creature)
        let stagedURL = try #require(token.asset?.url)
        #expect(stagedURL.isDescendant(of: Quartermaster.shared.directory))
        #expect(stagedURL.lastPathComponent == "Goblin Bailiff.webp")
        #expect(try Data(contentsOf: stagedURL) == Data(contentsOf: tokenURL))

        // Each token for the creature has a file of its own.
        #expect(Token(forCreature: creature).asset != token.asset)
    }

    @Test
    func `init(forCreature:) uses default image if file is missing`() throws {
        let creature = Creature(
            name: "Goblin Bailiff",
            source: "TEST",
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        let token = Token(forCreature: creature)
        #expect(token.asset == .defaultToken)
    }

    @Test
    func `init(forCreature:) uses default image if no tokenPath`() throws {
        let creature = Creature(
            name: "Goblin Bailiff",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)

        let token = Token(forCreature: creature)
        let asset = try #require(token.asset)
        #expect(asset == .defaultToken)
        #expect(asset.name == "Token.png")

        // The default image is used in place from the app bundle.
        let source = try #require(asset.url)
        #expect(source.isDescendant(of: Bundle.main.bundleURL))
        #expect(try Data(contentsOf: source).isEmpty == false)
    }
}
