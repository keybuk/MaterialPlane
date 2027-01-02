//
//  EntityIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct EntityIndexTests {
    /// Returns a book to index.
    /// - Returns: The listing of a book, without its text.
    /// - Throws: An error if its date of publication can't be made.
    static func book() throws -> Book {
        let published = DateComponents(calendar: Calendar(identifier: .iso8601), year: 2025, month: 2, day: 18)
        return try Book(
            name: "Monster Manifest (2025)",
            id: "XMF",
            source: "XMF",
            group: .core,
            published: #require(published.date),
        )
    }

    @Test
    func `init copies the keys of the content`() throws {
        let creature = Creature.preview("Goblin Bailiff", source: "XMF")

        let entityIndex = try EntityIndex(creature, entity: .creature)
        #expect(entityIndex.entity == .creature)
        #expect(entityIndex.name == "Goblin Bailiff")
        #expect(entityIndex.source == "XMF")
        #expect(entityIndex.edition == creature.edition)
    }

    @Test
    func `init copies the keys of a book`() throws {
        let book = try Self.book()

        let entityIndex = try EntityIndex(book, entity: .book)
        #expect(entityIndex.entity == .book)
        #expect(entityIndex.name == "Monster Manifest (2025)")
        #expect(entityIndex.source == "XMF")
        #expect(entityIndex.edition == book.edition)
    }

    @Test
    func `content(as:) is the content it was created for`() throws {
        let creature = Creature.preview("Goblin Bailiff", source: "XMF")

        let entityIndex = try EntityIndex(creature, entity: .creature)
        #expect(try entityIndex.content(as: Creature.self) == creature)
    }

    @Test
    func `content(as:) is the book it was created for`() throws {
        let book = try Self.book()

        let entityIndex = try EntityIndex(book, entity: .book)
        #expect(try entityIndex.content(as: Book.self).id == "XMF")
    }

    @Test
    func `content(as:) throws for content of another type`() throws {
        let creature = Creature.preview("Goblin Bailiff", source: "XMF")

        let entityIndex = try EntityIndex(creature, entity: .creature)
        #expect(throws: DecodingError.self) {
            try entityIndex.content(as: [String].self)
        }
    }
}
