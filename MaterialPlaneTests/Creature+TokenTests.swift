//
//  Creature+TokenTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/20/26.
//

import AppKit
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct CreatureTokenImageTests {
    @Test
    func `tokenImage returns image at tokenPath`() throws {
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

        #expect(creature.tokenImage.size == CGSize.square(1024))
    }

    @Test
    func `tokenImage returns default image if file is missing`() throws {
        let creature = Creature(
            name: "Goblin Bailiff",
            source: "TEST",
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        #expect(creature.tokenImage.size == NSImage(named: "Token")?.size)
    }

    @Test
    func `tokenImage returns default image if no tokenPath`() {
        let creature = Creature(
            name: "Goblin Bailiff",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)
        #expect(creature.tokenImage.size == NSImage(named: "Token")?.size)
    }
}

struct CreatureTokenURLTests {
    @Test
    func `tokenURL is set for a Creature with a tokenPath`() throws {
        let creature = Creature(
            name: "Goblin Bailiff",
            source: "TEST",
            hasToken: true,
        )
        try #require(creature.tokenPath != nil)

        let tokenURL = creature.tokenURL
        #expect(tokenURL != nil)
        #expect(tokenURL?.isDescendant(of: URL.applicationSupportDirectory) == true)
    }

    @Test
    func `tokenURL is nil for a Creature without a tokenPath`() {
        let creature = Creature(
            name: "Goblin Bailiff Archer",
            source: "TEST",
        )
        #expect(creature.tokenPath == nil)
        #expect(creature.tokenURL == nil)
    }
}
