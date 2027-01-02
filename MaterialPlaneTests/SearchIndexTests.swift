//
//  SearchIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Testing
@testable import MaterialPlane

struct SearchIndexTests {
    @Test
    func `counts are by source and kind of content`() {
        let searchIndex = SearchIndex(records: [
            SearchIndex.Record(entity: .creature, name: "Goblin Bailiff Boss", page: 143, source: "XMF"),
            SearchIndex.Record(entity: .creature, name: "Goblin Bailiff", page: 142, source: "XMF"),
            SearchIndex.Record(entity: .spell, name: "Compound Interest", page: 274, source: "XTH"),
            SearchIndex.Record(entity: .book, name: "Monster Manifest (2025)", source: "XMF"),
        ])

        #expect(searchIndex.counts == [
            "XMF": [.creature: 2, .book: 1],
            "XTH": [.spell: 1],
        ])
    }

    @Test
    func `counts leave out records without a kind of content or a source`() {
        let searchIndex = SearchIndex(records: [
            SearchIndex.Record(name: "Bestiary"),
            SearchIndex.Record(name: "Landlord's Screen", source: "Screen"),
            SearchIndex.Record(entity: .creature, name: "Goblin"),
        ])

        #expect(searchIndex.counts.isEmpty)
    }
}
