//
//  Dictionary+UpdatableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

struct DictionaryTests {
    @Test
    func `updateValue(forKey:with:) with existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a") { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:with:) with non-existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c") { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a", default: 2) { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with non-existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c", default: 2) { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2, "c": 3])
    }
}

struct OrderedDictionaryTests {
    @Test
    func `updateValue(forKey:with:) with existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a") { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:with:) with non-existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c") { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a", default: 2) { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with non-existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c", default: 2) { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2, "c": 3])
    }
}
