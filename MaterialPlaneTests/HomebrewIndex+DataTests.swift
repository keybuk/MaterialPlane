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
    {"ttnsp": {"name": "Tigtone & the Never-Stopping Prophecy", "source": "TTNSP", "id": "TTNSP"}}
    """

    static let meta = """
    {
        "Adult Swim; Tigtone & The Never-Stopping Prophecy.json":
            {"n": ["Tigtone & the Never-Stopping Prophecy"], "a": ["TTNSP"], "e": 0},
        "Sample - Giddy; Extinguish.json": {"n": ["Sample"], "a": ["Brew"], "e": 0, "s": "wip"}
    }
    """

    static let props = """
    {
        "action": {"action/Sample - Giddy; Extinguish.json": "action"},
        "adventure": {"adventure/Adult Swim; Tigtone & The Never-Stopping Prophecy.json": "adventure"},
        "monster": {"adventure/Adult Swim; Tigtone & The Never-Stopping Prophecy.json": "adventure"}
    }
    """

    static let sources = """
    {
        "GiddyAction": "action/Sample - Giddy; Extinguish.json",
        "TTNSP": "adventure/Adult Swim; Tigtone & The Never-Stopping Prophecy.json"
    }
    """

    static let timestamps = """
    {
        "action/Sample - Giddy; Extinguish.json": {"a": 0, "m": 1772404109},
        "adventure/Adult Swim; Tigtone & The Never-Stopping Prophecy.json":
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
            "action/Sample - Giddy; Extinguish.json": HomebrewIndex.File(
                entities: [.action],
                modified: Date(timeIntervalSince1970: 1_772_404_109),
                names: ["Sample"],
                sources: ["GiddyAction"],
            ),
            "adventure/Adult Swim; Tigtone & The Never-Stopping Prophecy.json": HomebrewIndex.File(
                added: Date(timeIntervalSince1970: 1_706_971_134),
                entities: [.adventure, .creature],
                modified: Date(timeIntervalSince1970: 1_791_576_245),
                names: ["Tigtone & the Never-Stopping Prophecy"],
                published: Date(timeIntervalSince1970: 1_604_361_600),
                sources: ["TTNSP"],
            ),
        ])
        #expect(homebrewIndex.publications == [
            HomebrewIndex.Publication(name: "Tigtone & the Never-Stopping Prophecy", id: "TTNSP", source: "TTNSP"),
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
