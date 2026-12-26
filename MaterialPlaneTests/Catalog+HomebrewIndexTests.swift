//
//  Catalog+HomebrewIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct CatalogHomebrewIndexTests {
    static let origin = Origin.homebrewRepository(
        GitHubRepository(owner: "TheGiddyLimit", name: "homebrew"),
        branch: "master",
    )

    @Test
    func `sources are those of each file, by path then identifier`() {
        let homebrewIndex = HomebrewIndex(
            files: [
                "creature/Bestiary.json": HomebrewIndex.File(names: ["Bestiary"], sources: ["Beasts"]),
                "collection/Both.json": HomebrewIndex.File(names: ["One", "Two"], sources: ["B", "A"]),
            ],
            publications: [],
        )

        let catalog = Catalog(origin: Self.origin, homebrewIndex: homebrewIndex)
        #expect(catalog.origin == Self.origin)
        #expect(catalog.sources.map(\.identifier) == ["A", "B", "Beasts"])
        #expect(catalog.sources.map(\.path) == [
            "collection/Both.json",
            "collection/Both.json",
            "creature/Bestiary.json",
        ])
        #expect(catalog.version == nil)
    }

    @Test
    func `sources are named for their adventure or book, their file, or their identifier`() {
        let homebrewIndex = HomebrewIndex(
            files: [
                "adventure/Prophecy.json": HomebrewIndex.File(
                    entities: [.adventure],
                    names: ["File Name"],
                    sources: ["TTNSP"],
                ),
                "collection/Both.json": HomebrewIndex.File(names: ["One", "Two"], sources: ["B", "A"]),
                "creature/Bestiary.json": HomebrewIndex.File(names: ["Bestiary"], sources: ["Beasts"]),
            ],
            publications: [
                HomebrewIndex.Publication(name: "Tigtone & the Never-Stopping Prophecy", id: "TTNSP", source: "TTNSP"),
            ],
        )

        let catalog = Catalog(origin: Self.origin, homebrewIndex: homebrewIndex)
        #expect(catalog.sources.map(\.name) == ["Tigtone & the Never-Stopping Prophecy", "A", "B", "Bestiary"])
    }

    @Test
    func `sources are adventures or books when the index lists them as either`() {
        let homebrewIndex = HomebrewIndex(
            files: [
                "adventure/Adventure.json": HomebrewIndex.File(entities: [.adventure, .book], sources: ["A"]),
                "book/Book.json": HomebrewIndex.File(entities: [.book, .creature], sources: ["B", "C"]),
            ],
            publications: [
                HomebrewIndex.Publication(name: "Adventure", id: "A", source: "A"),
                HomebrewIndex.Publication(name: "Book", id: "B", source: "B"),
            ],
        )

        let catalog = Catalog(origin: Self.origin, homebrewIndex: homebrewIndex)
        #expect(catalog.sources.map(\.kind) == [.adventure(.homebrew), .book(.homebrew), .other])
    }

    @Test
    func `sources are published when their file is, and have no counts`() {
        let published = Date(timeIntervalSince1970: 1_604_361_600)
        let homebrewIndex = HomebrewIndex(
            files: ["creature/Bestiary.json": HomebrewIndex.File(published: published, sources: ["Beasts"])],
            publications: [],
        )

        let catalog = Catalog(origin: Self.origin, homebrewIndex: homebrewIndex)
        #expect(catalog.sources.map(\.published) == [published])
        #expect(catalog.sources.map(\.counts) == [[:]])
    }
}
