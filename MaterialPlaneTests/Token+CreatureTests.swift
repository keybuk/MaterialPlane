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

struct TokenForCreatureTests {
    @Test
    func `init(forCreature:) sets creature`() {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        let token = Token(forCreature: creature)
        #expect(token.creature == creature)
    }

    @Test
    func `init(forCreature:) uses creature token image`() throws {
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

        try FileManager.default.copyItem(at: URL.resource("token-goblin-1024", extension: "webp"), to: tokenURL)

        let token = Token(forCreature: creature)
        #expect(token.asset != nil)
        #expect(try #require(token.asset).url == tokenURL.standardizedFileURL)
    }

    @Test
    func `init(forCreature:) uses default image if no tokenPath`() {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)

        let token = Token(forCreature: creature)
        #expect(token.asset == .defaultToken)
    }
}
