//
//  Token+PasteboardTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import AppKit
import CoreGraphics
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

@MainActor
struct TokenPasteboardTests {
    @Test
    func `pasteboardItem(imageURL:) returns item with token and image`() throws {
        let url = try URL.resource("token-owlbear-sublet-1024", extension: "webp").securityScopedBookmark()
        var token = try Token(fromSecurityScopedResource: url)
        token.position = CGPoint(x: 100, y: 150)
        token.size = .square(50)

        let asset = try #require(token.asset)
        let pasteboardItem = try #require(try token.pasteboardItem(imageURL: asset.url))
        #expect(pasteboardItem.types == [.token, .tokenImage])

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.position == token.position)
        #expect(pastedToken.size == token.size)
        #expect(pastedToken.creature == nil)
        #expect(try #require(pastedToken.asset).name == asset.name)

        // The pasted image is staged, so the token can be pasted into any dungeon.
        let pastedSource = try #require(pastedToken.asset?.url)
        #expect(pastedSource.isDescendant(of: Quartermaster.shared.directory))
        #expect(try Data(contentsOf: pastedSource).isEmpty == false)
    }

    @Test
    func `pasteboardItem(imageURL:) works with Creature`() throws {
        let creature = Creature(
            name: "Goblin Bailiff",
            source: "TEST",
        )
        var token = Token(forCreature: creature)
        token.position = CGPoint(x: 100, y: 150)

        let asset = try #require(token.asset)
        let pasteboardItem = try #require(try token.pasteboardItem(imageURL: asset.url))
        #expect(pasteboardItem.types == [.token, .tokenImage])

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(pastedToken.position == token.position)
        #expect(pastedToken.size == token.size)
        #expect(pastedToken.creature == token.creature)
        #expect(try #require(pastedToken.asset).name == asset.name)

        // The pasted image is staged, so the token can be pasted into any dungeon.
        let pastedSource = try #require(pastedToken.asset?.url)
        #expect(pastedSource.isDescendant(of: Quartermaster.shared.directory))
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

        let imageURL = try URL.resource("token-owlbear-sublet-1024", extension: "webp")
        let pasteboardItem = try #require(try token.pasteboardItem(imageURL: imageURL))
        #expect(try pasteboardItem.data(forType: .tokenImage) == Data(contentsOf: imageURL))

        let pastedToken = try #require(try pasteboardItem.token)
        #expect(try #require(pastedToken.asset).name == #require(token.asset).name)
        #expect(try Data(contentsOf: #require(pastedToken.asset?.url)) == Data(contentsOf: imageURL))
    }
}
