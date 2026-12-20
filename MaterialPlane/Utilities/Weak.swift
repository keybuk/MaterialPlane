//
//  Weak.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/18/26.
//

import Foundation

/// Holds a weak reference to a value.
struct Weak<Value: AnyObject> {
    /// Value referred to, or `nil` once it has been released.
    weak var value: Value?

    /// Create a weak reference.
    /// - Parameter value: Value to refer to.
    init(_ value: Value) {
        self.value = value
    }
}
