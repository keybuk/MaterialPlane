//
//  CGPoint+CGSize.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation

/// Extensions to CGPoint to perform numerical operations with CGSize representing a vector.
extension CGPoint {
    static func + (lhs: Self, rhs: Self) -> CGSize {
        CGSize(width: lhs.x + rhs.x, height: lhs.y + rhs.y)
    }

    static func - (lhs: Self, rhs: Self) -> CGSize {
        CGSize(width: lhs.x - rhs.x, height: lhs.y - rhs.y)
    }

    static func + (point: Self, size: CGSize) -> Self {
        Self(x: point.x + size.width, y: point.y + size.height)
    }

    static func += (point: inout Self, size: CGSize) {
        point.x += size.width
        point.y += size.height
    }

    static func - (point: Self, size: CGSize) -> Self {
        Self(x: point.x - size.width, y: point.y - size.height)
    }

    static func -= (point: inout Self, size: CGSize) {
        point.x -= size.width
        point.y -= size.height
    }

    static func * (point: Self, size: CGSize) -> Self {
        Self(x: point.x * size.width, y: point.y * size.height)
    }

    static func *= (point: inout Self, size: CGSize) {
        point.x *= size.width
        point.y *= size.height
    }

    static func / (point: Self, size: CGSize) -> Self {
        Self(x: point.x / size.width, y: point.y / size.height)
    }

    static func /= (point: inout Self, size: CGSize) {
        point.x /= size.width
        point.y /= size.height
    }

    /// Returns the remainder of this point divided by the given size using truncating division.
    /// - Parameter size: The size to use when dividing this point.
    /// - Returns: The remainder of this point divided by ``size`` using truncating division.
    ///
    /// For values `x` and `width` and their truncated integer quotient `qₓ`, the retained remainder `rₓ` satisfies `x
    /// == width * qₓ + rₓ`; the same holds true for `y`, `height`, `qᵧ`, and `rᵧ`.
    func truncatingRemainder(dividingBy size: CGSize) -> CGSize {
        CGSize(width: x.truncatingRemainder(dividingBy: size.width),
               height: y.truncatingRemainder(dividingBy: size.height))
    }
}
