//
//  Array+Type.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 2/8/26.
//

import Foundation

nonisolated extension Array {
    /// Returns an array containing the sequence’s elements that have the given type.
    /// - Parameter type: An element type.
    /// - Returns: An array of the elements matching `type`.
    func map<T>(_: T.Type) -> [T] {
        compactMap { $0 as? T }
    }

    /// The first element of the collection of the given type.
    /// - Parameter type: An element type.
    /// - Returns: The first element matching `type` or `nil`.
    func first<T>(_ type: T.Type) -> T? {
        map(type)
            .first
    }
}
