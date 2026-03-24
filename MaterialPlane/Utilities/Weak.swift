//
//  Weak.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/18/26.
//

import Foundation

/// Holds a weak reference to a value.
nonisolated struct Weak<Value: AnyObject> {
    weak var value: Value?

    init(_ value: Value) {
        self.value = value
    }
}
