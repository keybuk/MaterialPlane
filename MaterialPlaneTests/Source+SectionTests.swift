//
//  Source+SectionTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/30/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct CatalogSectionTests {
    @Test
    func `sources(in:) gives the sources of a section in the order of the catalog`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        let catalog = Catalog(
            origin: .site(url),
            sources: [
                Source(name: "Player's Handbook (2024)", identifier: "XPHB", kind: .book(.core)),
                Source(name: "Eberron: Rising from the Last War", identifier: "ERLW", kind: .book(.setting)),
                Source(name: "Monster Manual (2025)", identifier: "XMM", kind: .book(.core)),
            ],
        )
        #expect(catalog.sources(in: .coreRulebooks).map(\.identifier) == ["XPHB", "XMM"])
        #expect(catalog.sources(in: .adventures).isEmpty)
    }

    @Test
    func `sources(in:) gives the sources of the newest rules first`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        let catalog = Catalog(
            origin: .site(url),
            sources: [
                Source(name: "Core Rules", identifier: "CR", kind: .book(.core)),
                Source(name: "Player's Handbook (2014)", identifier: "PHB", kind: .book(.core), edition: .legacy),
                Source(name: "Player's Handbook (2024)", identifier: "XPHB", kind: .book(.core), edition: .modern),
                Source(name: "Monster Manual (2014)", identifier: "MM", kind: .book(.core), edition: .legacy),
                Source(name: "Monster Manual (2025)", identifier: "XMM", kind: .book(.core), edition: .modern),
            ],
        )
        #expect(catalog.sources(in: .coreRulebooks).map(\.identifier) == ["XPHB", "XMM", "PHB", "MM", "CR"])
    }
}

struct SourceSectionTests {
    @Test(arguments: [
        (Source.Kind.book(.core), Source.Section.coreRulebooks),
        (Source.Kind.book(.supplement), Source.Section.supplements),
        (Source.Kind.book(.supplementAlt), Source.Section.supplements),
        (Source.Kind.book(.setting), Source.Section.settings),
        (Source.Kind.book(.settingAlt), Source.Section.settings),
        (Source.Kind.book(.screen), Source.Section.otherBooks),
        (Source.Kind.book(.recipe), Source.Section.otherBooks),
        (Source.Kind.adventure(.supplement), Source.Section.adventures),
        (Source.Kind.adventure(.organizedPlay), Source.Section.adventures),
        (Source.Kind.other, Source.Section.otherSources),
    ])
    func `section follows the kind of the source`(kind: Source.Kind, section: Source.Section) {
        let source = Source(name: "Monster Manual (2025)", identifier: "XMM", kind: kind)
        #expect(source.section == section)
    }

    @Test
    func `sections are in the order they are shown`() {
        #expect(Source.Section.allCases == [
            .coreRulebooks,
            .supplements,
            .settings,
            .adventures,
            .otherBooks,
            .otherSources,
        ])
    }

    @Test(arguments: [
        (Source.Section.coreRulebooks, "Core Rulebooks"),
        (Source.Section.otherSources, "Other Sources"),
    ])
    func `name(locale:) is the heading of the section`(section: Source.Section, name: String) {
        #expect(section.name(locale: Locale(identifier: "en_US")) == name)
    }
}
