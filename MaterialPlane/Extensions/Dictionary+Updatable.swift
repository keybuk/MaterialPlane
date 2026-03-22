//
//  Dictionary+Updatable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/17/26.
//

import Foundation
import OrderedCollections

nonisolated protocol UpdatableDictionary {
    associatedtype Key: Hashable
    associatedtype Value

    subscript(_: Key) -> Value? { get set }

    @discardableResult
    mutating func updateValue(forKey key: Key,
                              with body: (inout Value) throws -> Void)
        rethrows -> Value?

    @discardableResult
    mutating func updateValue(forKey key: Key,
                              default defaultValue: @autoclosure () -> Value,
                              with body: (inout Value) throws -> Void)
        rethrows -> Value?
}

nonisolated extension UpdatableDictionary {
    /// Update a value in place.
    /// - Parameters:
    ///   - key: Key of value to update.
    ///   - body: A function that performs an in-place mutation on the dictionary value.
    /// - Returns: The replaced value or `nil` if it does not exist.
    @discardableResult
    mutating func updateValue(forKey key: Key,
                              with body: (inout Value) throws -> Void)
        rethrows -> Value?
    {
        if let value = self[key] {
            var newValue = value
            try body(&newValue)
            self[key] = newValue
            return value
        } else {
            return nil
        }
    }

    /// Update a value in place.
    /// - Parameters:
    ///   - key: Key of value to update.
    ///   - defaultValue: The default value to append if `key` doesn't exist in the dictionary.
    ///   - body: A function that performs an in-place mutation on the dictionary value.
    /// - Returns: The replaced value or `nil` if it does not exist.
    @discardableResult
    mutating func updateValue(forKey key: Key,
                              default defaultValue: @autoclosure () -> Value,
                              with body: (inout Value) throws -> Void)
        rethrows -> Value?
    {
        let value = self[key]
        var newValue = value ?? defaultValue()
        try body(&newValue)
        self[key] = newValue
        return value
    }
}

nonisolated extension Dictionary: UpdatableDictionary {}
nonisolated extension OrderedDictionary: UpdatableDictionary {}
