//
//  ChangelogTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct ChangelogTests {
    @Test
    func `latest is the last release`() {
        let changelog = Changelog(releases: [
            Changelog.Release(date: Date(timeIntervalSinceReferenceDate: 0), version: "2.41.0"),
            Changelog.Release(date: Date(timeIntervalSinceReferenceDate: 86400), title: "Emplaced", version: "2.42.0"),
        ])

        #expect(changelog.latest?.version == "2.42.0")
    }

    @Test
    func `latest is nil without releases`() {
        let changelog = Changelog(releases: [])
        #expect(changelog.latest == nil)
    }
}
