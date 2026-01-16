//
//  CGSize+CGSize.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation

extension CGSize {
    static prefix func - (size: Self) -> Self {
        Self(width: -size.width, height: -size.height)
    }

    static func + (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
    }

    static func += (lhs: inout Self, rhs: Self) {
        lhs.width += rhs.width
        lhs.height += rhs.height
    }

    static func - (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width - rhs.width, height: lhs.height - rhs.height)
    }

    static func -= (lhs: inout Self, rhs: Self) {
        lhs.width -= rhs.width
        lhs.height -= rhs.height
    }

    static func * (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width * rhs.width, height: lhs.height * rhs.height)
    }

    static func *= (lhs: inout Self, rhs: Self) {
        lhs.width *= rhs.width
        lhs.height *= rhs.height
    }

    static func / (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width / rhs.width, height: lhs.height / rhs.height)
    }

    static func /= (lhs: inout Self, rhs: Self) {
        lhs.width /= rhs.width
        lhs.height /= rhs.height
    }

    /// Returns the remainder of this size divided by the given size using truncating division.
    /// - Parameter value: The size to use when dividing this size.
    /// - Returns: The remainder of this size divided by ``size`` using truncating division.
    ///
    /// For values ``x`` and ``y`` and their truncated integer quotient `q`, the retained remainder `r`
    /// satisfies `x == y * q + r` for ``width`` and ``height``.
    func truncatingRemainder(dividingBy size: Self) -> Self {
        CGSize(width: width.truncatingRemainder(dividingBy: size.width),
               height: height.truncatingRemainder(dividingBy: size.height))
    }

    /// Returns this size constrained to a square aspect ratio.
    var constrainedToSquare: Self {
        Self(width: width.limitedTo(height),
             height: height.limitedTo(width))
    }

    /// Compare two sizes for near quality.
    /// - Parameters:
    ///   - other: Size to compare to.
    ///   - tolerance: Tolerance for comparison.
    /// - Returns: `true` if the two sizes are equal within `tolerance.`
    func isAlmostEqual(to other: Self,
                       tolerance: CGFloat = CGFloat.ulpOfOne.squareRoot())
        -> Bool
    {
        width.isAlmostEqual(to: other.width, tolerance: tolerance)
            && height.isAlmostEqual(to: other.height, tolerance: tolerance)
    }
}

/// Returns the absolute value of the given size.
/// - Parameter size: A size.
/// - Returns: The absolute value of ``size``.
func abs(_ size: CGSize) -> CGSize {
    CGSize(width: abs(size.width), height: abs(size.height))
}
