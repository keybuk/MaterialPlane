//
//  Changelog+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct ChangelogCodableTests {
    @Test
    func `decodes releases in order`() throws {
        let json = """
        [
            {"ver": "1.0.0", "date": "2016-12-18", "txt": "(Lost to time.)"},
            {"ver": "2.42.0", "title": "Emplaced", "date": "2026-12-05", "txt": "- Added content"}
        ]
        """

        let changelog = try JSONDecoder().decode(Changelog.self, from: Data(json.utf8))
        #expect(changelog.releases.map(\.version) == ["1.0.0", "2.42.0"])
        #expect(changelog.releases.map(\.title) == [nil, "Emplaced"])

        let components = try Calendar.current.dateComponents(
            [.year, .month, .day],
            from: #require(changelog.latest).date,
        )
        #expect(components == DateComponents(year: 2026, month: 12, day: 5))
    }

    @Test
    func `throws for a date that isn't a calendar date`() {
        let json = """
        [{"ver": "1.0.0", "date": "last Tuesday", "txt": ""}]
        """

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Changelog.self, from: Data(json.utf8))
        }
    }
}
