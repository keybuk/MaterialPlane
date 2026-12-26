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
            SearchIndex.Record(entity: .creature, name: "Goblin Boss", page: 143, source: "XMM"),
            SearchIndex.Record(entity: .creature, name: "Goblin Warrior", page: 142, source: "XMM"),
            SearchIndex.Record(entity: .spell, name: "Fireball", page: 274, source: "XPHB"),
            SearchIndex.Record(entity: .book, name: "Monster Manual (2024)", source: "XMM"),
        ])

        #expect(searchIndex.counts == [
            "XMM": [.creature: 2, .book: 1],
            "XPHB": [.spell: 1],
        ])
    }

    @Test
    func `counts leave out records without a kind of content or a source`() {
        let searchIndex = SearchIndex(records: [
            SearchIndex.Record(name: "Bestiary"),
            SearchIndex.Record(name: "Dungeon Master's Screen", source: "Screen"),
            SearchIndex.Record(entity: .creature, name: "Goblin"),
        ])

        #expect(searchIndex.counts.isEmpty)
    }
}
