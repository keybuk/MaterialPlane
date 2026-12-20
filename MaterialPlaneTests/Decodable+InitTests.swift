//
//  Decodable+InitTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct DecodableInitTests {
    struct Test: Codable {
        var string: String
        var int: Int
    }

    @Test
    func `init(from:) decodes a JSON object`() throws {
        let json = """
        {
            "string": "Test",
            "int": 42
        }
        """

        let value = try Test(from: #require(json.data(using: .utf8)))
        #expect(value.string == "Test")
        #expect(value.int == 42)
    }

    @Test
    func `init(from:using:) uses a custom JSONDecoder`() throws {
        let json = """
        "string": "Test",
        "int": 42
        """
        let decoder = JSONDecoder()
        decoder.assumesTopLevelDictionary = true

        let value = try Test(from: #require(json.data(using: .utf8)), using: decoder)
        #expect(value.string == "Test")
        #expect(value.int == 42)
    }
}
