//
//  CGSize+CGFloat.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation

extension CGSize {
    static func * (size: Self, multiplier: CGFloat) -> Self {
        Self(width: size.width * multiplier, height: size.height * multiplier)
    }

    static func *= (size: inout Self, multiplier: CGFloat) {
        size.width *= multiplier
        size.height *= multiplier
    }

    static func / (size: Self, multiplier: CGFloat) -> Self {
        Self(width: size.width / multiplier, height: size.height / multiplier)
    }

    static func /= (size: inout Self, multiplier: CGFloat) {
        size.width /= multiplier
        size.height /= multiplier
    }

    /// Returns the smaller of the width or height of the size.
    var min: CGFloat {
        Swift.min(width, height)
    }

    /// Returns the larger of the width or height of the size.
    var max: CGFloat {
        Swift.max(width, height)
    }

    /// Returns the smaller magnitude of the width or height of the size.
    var minMagnitude: CGFloat {
        Swift.min(abs(width), abs(height))
    }

    /// Returns the larger magnitude of the width or height of the size.
    var maxMagnitude: CGFloat {
        Swift.max(abs(width), abs(height))
    }

    /// Returns the remainder of this size divided by the given value using truncating division.
    /// - Parameter value: The value to use when dividing this size.
    /// - Returns: The remainder of this size divided by ``value`` using truncating division.
    ///
    /// For values ``width`` and ``value`` and their truncated integer quotient `qₓ`, the retained remainder `rₓ`
    /// satisfies `width == value * qₓ + rₓ`; the same holds true for `height`, `qᵧ`, and `rᵧ`.
    func truncatingRemainder(dividingBy value: CGFloat) -> Self {
        Self(width: width.truncatingRemainder(dividingBy: value),
             height: height.truncatingRemainder(dividingBy: value))
    }

    /// Creates a size representing a square of the given size.
    /// - Parameter size: A size.
    /// - Returns: A CGSize with width and height equal to ``size``.
    static func square(_ size: CGFloat) -> Self {
        Self(width: size, height: size)
    }
}
