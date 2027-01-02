//
//  ImporterErrorTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/30/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct ImporterErrorTests {
    @Test
    func `errorDescription of an unlisted source names the source`() throws {
        let error = ImporterError.unlisted("XMF")
        let errorDescription = try #require(error.errorDescription)
        #expect(errorDescription.contains("XMF"))
        #expect(error.localizedDescription == errorDescription)
    }
}
