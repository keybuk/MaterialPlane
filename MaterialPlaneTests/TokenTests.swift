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
        try #require(FileManager.default.fileExists(atPath: tokenURL.filePath) == false)

        try FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tokenURL.deletingLastPathComponent()) }

        try FileManager.default.copyItem(at: Resource["token-goblin-1024", extension: "webp"], to: tokenURL)

        let token = Token(forCreature: creature)
        #expect(token.asset != nil)
        #expect(token.asset.url == tokenURL.standardizedFileURL)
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

@MainActor
struct TokenFromURLTests {
    @Test
    func `init(fromSecurityScopedResource:) stages asset`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        let token = try Token(fromSecurityScopedResource: url)
        #expect(token.asset != nil)
        #expect(token.asset.name == url.lastPathComponent)

        let source = try #require(token.asset.url)
        #expect(source.isDescendant(of: AssetStage.shared.directory))
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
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

@MainActor
struct TokenPasteboardTests {
    @Test
    func `pasteboardItem(imageURL:) returns item with token and image`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        var token = try Token(fromSecurityScopedResource: url)
        token.position = CGPoint(x: 100, y: 150)
        token.size = .square(50)

        let pasteboardItem = try #require(try token.pasteboardItem(imageURL: token.asset.url))
        #expect(pasteboardItem.types == [.token, .tokenImage])

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.position == token.position)
        #expect(pastedToken.size == token.size)
        #expect(pastedToken.creature == nil)
        #expect(pastedToken.asset.name == token.asset.name)

        // The pasted image is staged, so the token can be pasted into any dungeon.
        let pastedSource = try #require(pastedToken.asset.url)
        #expect(pastedSource.isDescendant(of: AssetStage.shared.directory))
        #expect(try Data(contentsOf: pastedSource).isEmpty == false)
    }

    @Test
    func `pasteboardItem(imageURL:) works with Creature`() throws {
        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )
        var token = Token(forCreature: creature)
        token.position = CGPoint(x: 100, y: 150)

        let pasteboardItem = try #require(try token.pasteboardItem(imageURL: token.asset.url))
        #expect(pasteboardItem.types == [.token, .tokenImage])

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.position == token.position)
        #expect(pastedToken.size == token.size)
        #expect(pastedToken.creature == token.creature)
        #expect(pastedToken.asset.name == token.asset.name)

        // The pasted image is staged, so the token can be pasted into any dungeon.
        let pastedSource = try #require(pastedToken.asset.url)
        #expect(pastedSource.isDescendant(of: AssetStage.shared.directory))
        #expect(try Data(contentsOf: pastedSource).isEmpty == false)
    }

    @Test
    func `pasteboardItem(imageURL:) returns nil without an image`() throws {
        let token = Token(
            position: CGPoint(x: 100, y: 150),
            size: .square(50),
            asset: .filename("Token.png"),
        )

        #expect(try token.pasteboardItem(imageURL: nil) == nil)
    }

    @Test
    func `pasteboardItem(imageURL:) uses the given image`() throws {
        let token = Token(
            position: CGPoint(x: 100, y: 150),
            size: .square(50),
            asset: .filename("token-\(UUID().uuidString).webp"),
        )

        let imageURL = try Resource["token-goblin-1024", extension: "webp"]
        let pasteboardItem = try #require(try token.pasteboardItem(imageURL: imageURL))
        #expect(try pasteboardItem.data(forType: .tokenImage) == Data(contentsOf: imageURL))

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.asset.name == token.asset.name)
        #expect(try Data(contentsOf: #require(pastedToken.asset.url)) == Data(contentsOf: imageURL))
    }
}
