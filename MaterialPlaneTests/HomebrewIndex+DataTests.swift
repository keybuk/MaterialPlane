//
//  HomebrewIndex+DataTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct HomebrewIndexDataTests {
    static let adventureBookIDs = """
    {"tnel": {"name": "Tenants & the Never-Ending Lease", "source": "TNEL", "id": "TNEL"}}
    """

    static let meta = """
    {
        "Leasehold Press; Tenants & The Never-Ending Lease.json":
            {"n": ["Tenants & the Never-Ending Lease"], "a": ["TNEL"], "e": 0},
        "Sample - Bailiff; Evict.json": {"n": ["Sample"], "a": ["Brew"], "e": 0, "s": "wip"}
    }
    """

    static let props = """
    {
        "action": {"action/Sample - Bailiff; Evict.json": "action"},
        "adventure": {"adventure/Leasehold Press; Tenants & The Never-Ending Lease.json": "adventure"},
        "monster": {"adventure/Leasehold Press; Tenants & The Never-Ending Lease.json": "adventure"}
    }
    """

    static let sources = """
    {
        "BailiffAction": "action/Sample - Bailiff; Evict.json",
        "TNEL": "adventure/Leasehold Press; Tenants & The Never-Ending Lease.json"
    }
    """

    static let timestamps = """
    {
        "action/Sample - Bailiff; Evict.json": {"a": 0, "m": 1772404109},
        "adventure/Leasehold Press; Tenants & The Never-Ending Lease.json":
            {"a": 1706971134, "m": 1791576245, "p": 1604361600}
    }
    """

    @Test
    func `init brings the five indexes together by file`() throws {
        let homebrewIndex = try HomebrewIndex(
            adventureBookIDs: Data(Self.adventureBookIDs.utf8),
            meta: Data(Self.meta.utf8),
            props: Data(Self.props.utf8),
            sources: Data(Self.sources.utf8),
            timestamps: Data(Self.timestamps.utf8),
        )

        #expect(homebrewIndex.files == [
            "action/Sample - Bailiff; Evict.json": HomebrewIndex.File(
                entities: [.action],
                modified: Date(timeIntervalSince1970: 1_772_404_109),
                names: ["Sample"],
                sources: ["BailiffAction"],
            ),
            "adventure/Leasehold Press; Tenants & The Never-Ending Lease.json": HomebrewIndex.File(
                added: Date(timeIntervalSince1970: 1_706_971_134),
                entities: [.adventure, .creature],
                modified: Date(timeIntervalSince1970: 1_791_576_245),
                names: ["Tenants & the Never-Ending Lease"],
                published: Date(timeIntervalSince1970: 1_604_361_600),
                sources: ["TNEL"],
            ),
        ])
        #expect(homebrewIndex.publications == [
            HomebrewIndex.Publication(name: "Tenants & the Never-Ending Lease", id: "TNEL", source: "TNEL"),
        ])
    }

    @Test
    func `init holds every source of a file`() throws {
        let sources = """
        {"A": "collection/Both.json", "B": "collection/Both.json"}
        """
        let homebrewIndex = try HomebrewIndex(
            adventureBookIDs: Data("{}".utf8),
            meta: Data("{}".utf8),
            props: Data("{}".utf8),
            sources: Data(sources.utf8),
            timestamps: Data("{}".utf8),
        )

        #expect(homebrewIndex.files == ["collection/Both.json": HomebrewIndex.File(sources: ["A", "B"])])
    }

    @Test
    func `init throws for an index that isn't valid`() {
        #expect(throws: DecodingError.self) {
            try HomebrewIndex(
                adventureBookIDs: Data("{}".utf8),
                meta: Data("{}".utf8),
                props: Data("[]".utf8),
                sources: Data("{}".utf8),
                timestamps: Data("{}".utf8),
            )
        }
    }
}
