//
//  SourceTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct SourceTests {
    @Test
    func `init(adventure:) is an adventure in its group`() throws {
        let json = """
        {"name": "Lost Deposit of Fenderwell", "id": "LDoF", "source": "LDoF", "group": "supplement",
         "cover": {"type": "internal", "path": "covers/LDoF.webp"}, "published": "2014-07-15",
         "storyline": "Starter Flat", "level": {"start": 1, "end": 5}, "contents": []}
        """
        let adventure = try JSONDecoder().decode(Adventure.self, from: Data(json.utf8))

        let source = Source(adventure: adventure)
        #expect(source == Source(
            name: "Lost Deposit of Fenderwell",
            identifier: "LDoF",
            kind: .adventure(.supplement),
            published: adventure.published,
            edition: .legacy,
            cover: .path("covers/LDoF.webp"),
        ))
    }

    @Test
    func `init(book:) is a book in its group`() throws {
        let json = """
        {"name": "Monster Manifest (2025)", "id": "XMF", "source": "XMF", "group": "core",
         "cover": {"type": "internal", "path": "covers/XMF.webp"}, "published": "2025-02-18", "contents": []}
        """
        let book = try JSONDecoder().decode(Book.self, from: Data(json.utf8))

        let source = Source(book: book)
        #expect(source == Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
            published: book.published,
            edition: .modern,
            cover: .path("covers/XMF.webp"),
        ))
    }

    @Test
    func `init(book:) takes its identifier from the source of the book`() throws {
        let json = """
        {"name": "Plane Lease: Amortizet", "id": "PL-A", "source": "PLA", "group": "supplement-alt",
         "published": "2017-07-06", "contents": []}
        """
        let book = try JSONDecoder().decode(Book.self, from: Data(json.utf8))

        let source = Source(book: book)
        #expect(source.identifier == "PLA")
    }

    @Test
    func `init(unlistedSource:) is neither a book nor an adventure`() {
        let unlistedSource = UnlistedSource(name: "Vecna Dossier", source: "VD")

        let source = Source(unlistedSource: unlistedSource)
        #expect(source == Source(name: "Vecna Dossier", identifier: "VD", kind: .other))
    }

    @Test(arguments: [
        Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
            published: Date(timeIntervalSinceReferenceDate: 0),
            cover: .path("covers/XMF.webp"),
            counts: [.creature: 503, .table: 16],
        ),
        Source(name: "Lost Deposit of Fenderwell", identifier: "LDoF", kind: .adventure(.supplement)),
        Source(name: "Bestiary", identifier: "Beasts", kind: .other, path: "creature/Bestiary.json"),
    ])
    func `decodes as it was encoded`(source: Source) throws {
        let data = try JSONEncoder().encode(source)
        #expect(try JSONDecoder().decode(Source.self, from: data) == source)
    }
}
