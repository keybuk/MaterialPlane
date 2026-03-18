//
//  DictionaryTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/17/26.
//

import Testing
@testable import MaterialPlane

struct DictionaryTests {
    @Test
    func `modifyValue(forKey:using:) with existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.modifyValue(forKey: "a") { $0 += 1 } == 2)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `modifyValue(forKey:using:) with non-existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.modifyValue(forKey: "c") { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2])
    }
}
