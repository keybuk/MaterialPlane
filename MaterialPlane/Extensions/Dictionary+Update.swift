//
//  Dictionary+Update.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/17/26.
//

import Foundation

nonisolated extension Dictionary {
    /// Modify a value in place.
    /// - Parameters:
    ///   - key: Key of value to modify.
    ///   - body: A function that performs an in-place mutation on the dictionary value.
    /// - Returns: The modified value or `nil` if it does not exist.
    @discardableResult
    mutating func modifyValue(forKey key: Key,
                              with body: (inout Value) throws -> Void)
        rethrows -> Value?
    {
        if var value = self[key] {
            try body(&value)
            self[key] = value
            return value
        } else {
            return nil
        }
    }
}
