//
//  CreatureTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/20/26.
//

import AppKit
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

private class BundleLocator: NSObject {}

struct CreatureTokenURLTests {
    @Test
    func `tokenURL is set for a Creature with a tokenPath`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
            hasToken: true,
        )
        try #require(creature.tokenPath != nil)

        let tokenURL = creature.tokenURL
        #expect(tokenURL != nil)
        #expect(try #require(tokenURL?.standardizedFileURL.path)
            .hasPrefix(URL.applicationSupportDirectory.standardizedFileURL.path))
    }

    @Test
    func `tokenURL is nil for a Creature without a tokenPath`() {
        let creature = Creature(
            name: "Goblin Archer",
            source: "TEST",
        )
        #expect(creature.tokenPath == nil)
        #expect(creature.tokenURL == nil)
    }
}

struct CreatureTokenImageTests {
    @Test
    func `tokenImage returns image at tokenPath`() throws {
        // Tests run in parallel, so use a unique source here otherwise the token existing changes other tests.
        let creature = Creature(
            name: "Goblin Warrior",
            source: UUID().uuidString,
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.standardizedFileURL.path) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        let resourceURL = try #require(
            Bundle(for: BundleLocator.self)
                .url(forResource: "token-goblin-1024", withExtension: "webp"),
            "Missing test resource",
        )
        try FileManager.default.copyItem(at: resourceURL, to: tokenURL)

        #expect(creature.tokenImage.size == CGSize.square(1024))
    }

    @Test
    func `tokenImage returns default image if file is missing`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.standardizedFileURL.path) == false)

        #expect(creature.tokenImage.size == NSImage(resource: .token).size)
    }

    @Test
    func `tokenImage returns default image if no tokenPath`() {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)
        #expect(creature.tokenImage.size == NSImage(resource: .token).size)
    }
}
