//
//  SearchIndex+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct SearchIndexCodableTests {
    @Test
    func `decodes records with the sources their numbers stand for`() throws {
        let json = """
        {
            "x": [
                {"id": 0, "c": 1, "u": "goblin%20bailiff%20boss_xmf", "p": 143, "s": 1, "h": 1,
                 "n": "Goblin Bailiff Boss"},
                {"id": 1, "c": 2, "u": "compound%20interest_xth", "p": 274, "s": 0, "h": 1, "r2": 1,
                 "n": "Compound Interest"}
            ],
            "m": {"s": {"XTH": 0, "XMF": 1}}
        }
        """

        let searchIndex = try JSONDecoder().decode(SearchIndex.self, from: Data(json.utf8))
        #expect(searchIndex.records == [
            SearchIndex.Record(entity: .creature, name: "Goblin Bailiff Boss", page: 143, source: "XMF"),
            SearchIndex.Record(entity: .spell, name: "Compound Interest", page: 274, source: "XTH"),
        ])
    }

    @Test
    func `decodes a source given as its identifier`() throws {
        let json = """
        {
            "x": [
                {"id": 0, "c": 30, "u": "spellcasting_surveyor_sfa_1_sfa", "p": 7, "s": "SFA", "h": 1,
                 "n": "Surveyor 1; Spellcasting", "uh": "surveyor_sfa,state:feature=s0-0"}
            ],
            "m": {"s": {"SFA": 0}}
        }
        """

        let searchIndex = try JSONDecoder().decode(SearchIndex.self, from: Data(json.utf8))
        #expect(searchIndex.records == [
            SearchIndex.Record(entity: .classFeature, name: "Surveyor 1; Spellcasting", page: 7, source: "SFA"),
        ])
    }

    @Test
    func `decodes a record without a source or a page`() throws {
        let json = """
        {
            "x": [{"n": "Bestiary", "c": 45, "u": "bestiary.html", "r": 1, "r2": 1, "id": 0}],
            "m": {"s": {}}
        }
        """

        let searchIndex = try JSONDecoder().decode(SearchIndex.self, from: Data(json.utf8))
        #expect(searchIndex.records == [SearchIndex.Record(name: "Bestiary")])
    }

    @Test(arguments: [
        (1, Entity.creature),
        (8, Entity.optionalFeature),
        (21, Entity.disease),
        (25, Entity.table),
        (56, Entity.vehicleUpgrade),
        (57, Entity.crochetPattern),
    ])
    func `decodes the kind of content of a category`(category: Int, entity: Entity) throws {
        let json = """
        {"x": [{"id": 0, "c": \(category), "u": "", "s": 0, "n": "Name"}], "m": {"s": {"XTH": 0}}}
        """

        let searchIndex = try JSONDecoder().decode(SearchIndex.self, from: Data(json.utf8))
        #expect(searchIndex.records.map(\.entity) == [entity])
    }

    @Test(arguments: [18, 45, 999])
    func `decodes no kind of content for a category without any`(category: Int) throws {
        let json = """
        {"x": [{"id": 0, "c": \(category), "u": "", "s": 0, "n": "Name"}], "m": {"s": {"XTH": 0}}}
        """

        let searchIndex = try JSONDecoder().decode(SearchIndex.self, from: Data(json.utf8))
        #expect(searchIndex.records.map(\.entity) == [nil])
    }

    @Test
    func `throws for the number of a source the metadata lacks`() {
        let json = """
        {"x": [{"id": 0, "c": 1, "u": "", "s": 3, "n": "Name"}], "m": {"s": {"XTH": 0}}}
        """

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(SearchIndex.self, from: Data(json.utf8))
        }
    }
}
