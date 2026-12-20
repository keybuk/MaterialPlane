//
//  Dictionary+Updatable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/17/26.
//

import Foundation
import OrderedCollections

/// Dictionary whose values can be updated in place.
protocol UpdatableDictionary {
    /// Type of the dictionary's keys.
    associatedtype Key: Hashable

    /// Type of the dictionary's values.
    associatedtype Value

    /// Value for a key, or `nil` if the key isn't in the dictionary.
    subscript(_: Key) -> Value? { get set }

    /// Update a value in place.
    /// - Parameters:
    ///   - key: Key of value to update.
    ///   - body: A function that performs an in-place mutation on the dictionary value.
    /// - Returns: The replaced value or `nil` if it does not exist.
    @discardableResult
    mutating func updateValue<E>(forKey key: Key,
                                 with body: (inout Value) throws(E) -> Void)
        throws(E) -> Value?

    /// Update a value in place.
    /// - Parameters:
    ///   - key: Key of value to update.
    ///   - defaultValue: The default value to append if `key` doesn't exist in the dictionary.
    ///   - body: A function that performs an in-place mutation on the dictionary value.
    /// - Returns: The replaced value or `nil` if it does not exist.
    @discardableResult
    mutating func updateValue<E>(forKey key: Key,
                                 default defaultValue: @autoclosure () -> Value,
                                 with body: (inout Value) throws(E) -> Void)
        throws(E) -> Value?
}

extension UpdatableDictionary {
    /// Update a value in place.
    /// - Parameters:
    ///   - key: Key of value to update.
    ///   - body: A function that performs an in-place mutation on the dictionary value.
    /// - Returns: The replaced value or `nil` if it does not exist.
    @discardableResult
    mutating func updateValue<E>(forKey key: Key,
                                 with body: (inout Value) throws(E) -> Void)
        throws(E) -> Value?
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
    mutating func updateValue<E>(forKey key: Key,
                                 default defaultValue: @autoclosure () -> Value,
                                 with body: (inout Value) throws(E) -> Void)
        throws(E) -> Value?
    {
        let value = self[key]
        var newValue = value ?? defaultValue()
        try body(&newValue)
        self[key] = newValue
        return value
    }
}

extension Dictionary: UpdatableDictionary {}
extension OrderedDictionary: UpdatableDictionary {}
