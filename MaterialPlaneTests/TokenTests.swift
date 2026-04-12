//
//  TokenTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/22/26.
//

import AppKit
import CoreGraphics
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct TokenFrameTests {
    @Test
    func `frame returns bounds of token`() {
        let token = Token(position: CGPoint(x: 150, y: 200),
                          size: .square(50))
        #expect(token.frame == CGRect(origin: CGPoint(x: 125, y: 175),
                                      size: .square(50)))
    }

    @Test
    func `frame includes rotation`() {
        let angledSide: CGFloat = 50 * 2.squareRoot()
        let token = Token(position: CGPoint(x: 150, y: 200),
                          size: .square(50),
                          rotation: .pi / 4)

        #expect(token.frame.isAlmostEqual(to: CGRect(origin: CGPoint(x: 150 - angledSide / 2, y: 200 - angledSide / 2),
                                                     size: .square(angledSide))))
    }
}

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
        try #require(FileManager.default.fileExists(atPath: tokenURL.standardizedFileURL.path) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"], to: tokenURL)

        let token = Token(forCreature: creature)
        #expect(token.fileWrapper != nil)
        #expect(token.fileWrapper.isRegularFile)
        #expect(token.fileWrapper.preferredFilename == "Goblin Warrior.webp")
        #expect(token.fileWrapper.filename == token.fileWrapper.preferredFilename)
        #expect(!token.fileWrapper.fileAttributes.isEmpty)
        #expect(token.fileWrapper.regularFileContents != nil)
    }

    @Test
    func `init(forCreature:) creates wrapper default image if no tokenPath`() {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        #expect(creature.tokenURL == nil)

        let token = Token(forCreature: creature)
        #expect(token.fileWrapper != nil)
        #expect(token.fileWrapper.filename == nil)
        #expect(token.fileWrapper.preferredFilename == "Goblin Warrior.png")
        #expect(token.fileWrapper.regularFileContents != nil)
    }
}

struct TokenFromURLTests {
    @Test
    func `init(fromSecurityScopedResource:) creates fileWrapper`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        let token = try Token(fromSecurityScopedResource: url)
        #expect(token.fileWrapper != nil)
        #expect(token.fileWrapper.preferredFilename == url.lastPathComponent)
    }

    @Test
    func `init(fromSecurityScopedResource:) sets default properties`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        let token = try Token(fromSecurityScopedResource: url)
        #expect(token.position == .zero)
        #expect(token.size == .zero)
        #expect(token.rotation == 0)
        #expect(token.creature == nil)
    }
}

struct TokenPasteboardTests {
    @Test
    func `pasteboardItem returns item with token and image`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        var token = try Token(fromSecurityScopedResource: url)
        token.position = CGPoint(x: 100, y: 150)
        token.size = .square(50)

        let pasteboardItem = try #require(try token.pasteboardItem)
        #expect(pasteboardItem.types == [.token, .tokenImage])

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.position == token.position)
        #expect(pastedToken.size == token.size)
        #expect(pastedToken.creature == nil)
        #expect(pastedToken.fileWrapper.preferredFilename == token.fileWrapper.preferredFilename)
    }

    @Test
    func `pasteboardItem works with Creature`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        var token = Token(forCreature: creature)
        token.position = CGPoint(x: 100, y: 150)

        let pasteboardItem = try #require(try token.pasteboardItem)
        #expect(pasteboardItem.types == [.token, .tokenImage])

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.position == token.position)
        #expect(pastedToken.size == token.size)
        #expect(pastedToken.creature == token.creature)
        #expect(pastedToken.fileWrapper.preferredFilename == token.fileWrapper.preferredFilename)
    }

    @Test
    func `pasteboardItem works with unsaved FileWrapper`() throws {
        let token = Token(
            position: CGPoint(x: 100, y: 150),
            size: .square(50),
            fileWrapper: FileWrapper(regularFileWithContents: Data()),
        )
        token.fileWrapper.preferredFilename = "Token.png"
        #expect(token.fileWrapper.filename == nil)

        let pasteboardItem = try #require(try token.pasteboardItem)
        #expect(pasteboardItem.types == [.token, .tokenImage])

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.position == token.position)
        #expect(pastedToken.size == token.size)
        #expect(pastedToken.creature == token.creature)
        #expect(pastedToken.fileWrapper.preferredFilename == token.fileWrapper.preferredFilename)
    }
}
