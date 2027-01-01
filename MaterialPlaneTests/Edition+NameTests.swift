//
//  Edition+NameTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct EditionNameTests {
    @Test(arguments: [
        (Edition.legacy, "5e (2014)"),
        (Edition.modern, "5.5e (2024)"),
    ])
    func `name(locale:) names the edition with the year of its rules`(edition: Edition, name: String) {
        #expect(edition.name(locale: Locale(identifier: "en_US")) == name)
    }
}
