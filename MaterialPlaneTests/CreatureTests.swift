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
        #expect(tokenURL?.isDescendant(of: URL.applicationSupportDirectory) == true)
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
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"], to: tokenURL)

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
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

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

struct CreatureTokenFileWrapperTests {
    @Test
    func `tokenFileWrapper returns wrapper for image at tokenPath`() throws {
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

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"], to: tokenURL)

        let fileWrapper = creature.tokenFileWrapper
        #expect(fileWrapper.isRegularFile)
        #expect(fileWrapper.preferredFilename == "Goblin Warrior.webp")
        #expect(fileWrapper.filename == fileWrapper.preferredFilename)
        #expect(!fileWrapper.fileAttributes.isEmpty)
        #expect(fileWrapper.regularFileContents != nil)
    }

    @Test
    func `tokenFileWrapper returns wrapper for default image if file is missing`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
            hasToken: true,
        )
        let tokenURL = try #require(creature.tokenURL)
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        let fileWrapper = creature.tokenFileWrapper
        #expect(fileWrapper.filename == nil)
        #expect(fileWrapper.preferredFilename == "Goblin Warrior.png")
        #expect(fileWrapper.regularFileContents != nil)
    }

    @Test
    func `tokenFileWrapper returns wrapper for default image if no tokenPath`() {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)

        let fileWrapper = creature.tokenFileWrapper
        #expect(fileWrapper.filename == nil)
        #expect(fileWrapper.preferredFilename == "Goblin Warrior.png")
        #expect(fileWrapper.regularFileContents != nil)
    }

    @Test
    func `tokenFileWrapper returns wrapper with generic name if no name`() {
        let creature = Creature()
        #expect(creature.tokenURL == nil)

        let fileWrapper = creature.tokenFileWrapper
        #expect(fileWrapper.filename == nil)
        #expect(fileWrapper.preferredFilename == "Token.png")
        #expect(fileWrapper.regularFileContents != nil)
    }
}

struct SizeGridSquaresTests {
    static let expectedValues = [
        (Size.fine, 1),
        (Size.diminutive, 1),
        (Size.tiny, 1),
        (Size.small, 1),
        (Size.medium, 1),
        (Size.large, 2),
        (Size.huge, 3),
        (Size.gargantuan, 4),
        (Size.colossal, 4),
        (Size.varies, 1),
    ]

    @Test(arguments: expectedValues)
    func `gridSquares has expected value`(size: Size, expectedValue: Int) {
        #expect(size.gridSquares == expectedValue)
    }
}
