//
//  Token+URLTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import MaterialPlane

@MainActor
struct TokenFromURLTests {
    @Test
    func `init(fromSecurityScopedResource:) stages asset`() throws {
        let url = try URL.resource("token-owlbear-sublet-1024", extension: "webp").securityScopedBookmark()
        let token = try Token(fromSecurityScopedResource: url)
        #expect(token.asset != nil)
        #expect(try #require(token.asset).name == url.lastPathComponent)

        let source = try #require(token.asset?.url)
        #expect(source.isDescendant(of: Quartermaster.shared.directory))
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
    }

    @Test
    func `init(fromSecurityScopedResource:) sets default properties`() throws {
        let url = try URL.resource("token-owlbear-sublet-1024", extension: "webp").securityScopedBookmark()
        let token = try Token(fromSecurityScopedResource: url)
        #expect(token.position == .zero)
        #expect(token.size == .zero)
        #expect(token.rotation == 0)
        #expect(token.creature == nil)
    }
}
