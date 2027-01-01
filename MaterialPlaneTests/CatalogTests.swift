//
//  CatalogTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct CatalogTests {
    static let origin = Origin.site(URL(filePath: "/5etools"))

    static let adventuresJSON = """
    {"adventure": [
        {"name": "Lost Mine of Phandelver", "id": "LMoP", "source": "LMoP", "group": "supplement",
         "published": "2014-07-15", "storyline": "Starter Set", "level": {"start": 1, "end": 5}, "contents": []},
        {"name": "Theros: No Silent Secret", "id": "MOT-NSS", "source": "MOT", "parentSource": "MOT",
         "group": "supplement", "published": "2020-06-02", "storyline": "Mythic Odysseys of Theros",
         "level": {"start": 1, "end": 2}, "contents": []}
    ]}
    """

    static let booksJSON = """
    {"book": [
        {"name": "Monster Manual (2025)", "id": "XMM", "source": "XMM", "group": "core", "published": "2025-02-18",
         "contents": []},
        {"name": "Mythic Odysseys of Theros", "id": "MOT", "source": "MOT", "group": "setting",
         "published": "2020-06-02", "contents": []}
    ]}
    """

    @Test
    func `editions are those of books, adventures and unlisted sources`() throws {
        let catalog = try Catalog(
            origin: Self.origin,
            changelog: Changelog(releases: []),
            books: JSONDecoder().decode(Books.self, from: Data(Self.booksJSON.utf8)),
            adventures: JSONDecoder().decode(Adventures.self, from: Data(Self.adventuresJSON.utf8)),
            unlistedSources: UnlistedSources(),
            searchIndex: SearchIndex(records: []),
        )

        #expect(catalog.editions["XMM"] == .modern)
        #expect(catalog.editions["MOT"] == .legacy)
        #expect(catalog.editions["LMoP"] == .legacy)
        #expect(catalog.editions["ESK"] == .legacy)
        #expect(catalog.editions["$MP"] == nil)
    }

    @Test
    func `sources are books, then adventures, then others by identifier`() throws {
        let catalog = try Catalog(
            origin: Self.origin,
            changelog: Changelog(releases: []),
            books: JSONDecoder().decode(Books.self, from: Data(Self.booksJSON.utf8)),
            adventures: JSONDecoder().decode(Adventures.self, from: Data(Self.adventuresJSON.utf8)),
            unlistedSources: UnlistedSources(),
            searchIndex: SearchIndex(records: [
                SearchIndex.Record(entity: .creature, name: "Vecna the Archlich", source: "VD"),
                SearchIndex.Record(entity: .item, name: "Bag of Scolding", source: "HAT-LMI"),
            ]),
        )

        #expect(catalog.origin == Self.origin)
        #expect(catalog.sources.map(\.identifier) == ["XMM", "MOT", "LMoP", "HAT-LMI", "VD"])
        #expect(catalog.sources.map(\.kind) == [
            .book(.core),
            .book(.setting),
            .adventure(.supplement),
            .other,
            .other,
        ])
    }

    @Test
    func `sources that are both a book and an adventure are offered as the book`() throws {
        let catalog = try Catalog(
            origin: Self.origin,
            changelog: Changelog(releases: []),
            books: JSONDecoder().decode(Books.self, from: Data(Self.booksJSON.utf8)),
            adventures: JSONDecoder().decode(Adventures.self, from: Data(Self.adventuresJSON.utf8)),
            unlistedSources: UnlistedSources(),
            searchIndex: SearchIndex(records: []),
        )

        let sources = catalog.sources.filter { $0.identifier == "MOT" }
        #expect(sources.map(\.name) == ["Mythic Odysseys of Theros"])
    }

    @Test
    func `sources hold their counts from the search index`() throws {
        let catalog = try Catalog(
            origin: Self.origin,
            changelog: Changelog(releases: []),
            books: JSONDecoder().decode(Books.self, from: Data(Self.booksJSON.utf8)),
            adventures: [],
            unlistedSources: UnlistedSources(),
            searchIndex: SearchIndex(records: [
                SearchIndex.Record(entity: .creature, name: "Goblin Boss", page: 143, source: "XMM"),
                SearchIndex.Record(entity: .creature, name: "Goblin Warrior", page: 142, source: "XMM"),
            ]),
        )

        #expect(catalog.sources.map(\.counts) == [[.creature: 2], [:]])
    }

    @Test
    func `other sources are named where a name is known`() throws {
        let catalog = Catalog(
            origin: Self.origin,
            changelog: Changelog(releases: []),
            books: [],
            adventures: [],
            unlistedSources: UnlistedSources(),
            searchIndex: SearchIndex(records: [
                SearchIndex.Record(entity: .creature, name: "Vecna the Archlich", source: "VD"),
                SearchIndex.Record(entity: .creature, name: "Owlbear", source: "Unknown"),
            ]),
        )

        #expect(catalog.sources.map(\.name) == ["Unknown", "Vecna Dossier"])
        #expect(try #require(catalog.sources.last).published != nil)
    }

    @Test
    func `other sources that the search index lacks are left out`() {
        let catalog = Catalog(
            origin: Self.origin,
            changelog: Changelog(releases: []),
            books: [],
            adventures: [],
            unlistedSources: UnlistedSources(),
            searchIndex: SearchIndex(records: []),
        )

        #expect(catalog.sources.isEmpty)
    }

    @Test
    func `version is that of the latest release`() {
        let catalog = Catalog(
            origin: Self.origin,
            changelog: Changelog(releases: [
                Changelog.Release(date: Date(timeIntervalSinceReferenceDate: 0), version: "2.41.0"),
                Changelog.Release(date: Date(timeIntervalSinceReferenceDate: 86400), version: "2.42.0"),
            ]),
            books: [],
            adventures: [],
            unlistedSources: UnlistedSources(),
            searchIndex: SearchIndex(records: []),
        )

        #expect(catalog.version == "2.42.0")
        #expect(catalog.origin == Self.origin.with(version: "2.42.0"))
    }
}
