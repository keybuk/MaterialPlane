//
//  CGSize+Math.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

extension CGSize {
    /// Returns this size rounded to an integral value using the specified rounding rule.
    /// - Parameter rule: The rounding rule to use.
    /// - Returns: The integral size found by rounding using `rule`.
    func rounded(_ rule: FloatingPointRoundingRule) -> Self {
        Self(width: width.rounded(rule),
             height: height.rounded(rule))
    }

    /// Returns this size rounded to a nearest multiple of the given size using the specified rounding rule.
    /// - Parameters:
    ///   - size: Size to round to.
    ///   - rule: The rounding rule to use.
    /// - Returns: The integral size rounded to the nearest multiple of `size` using `rule`.
    func rounded(toMultipleOf size: Self,
                 rule: FloatingPointRoundingRule = .toNearestOrAwayFromZero)
        -> Self
    {
        Self(width: width.rounded(toMultipleOf: size.width, rule: rule),
             height: height.rounded(toMultipleOf: size.height, rule: rule))
    }

    /// Returns the remainder of this size divided by the given size using truncating division.
    /// - Parameter size: The size to use when dividing this size.
    /// - Returns: The remainder of this size divided by `size` using truncating division.
    ///
    /// For values `x` and `y` and their truncated integer quotient `q`, the retained remainder `r`
    /// satisfies `x == y * q + r` for `width` and `height`.
    func truncatingRemainder(dividingBy size: Self) -> Self {
        CGSize(width: width.truncatingRemainder(dividingBy: size.width),
               height: height.truncatingRemainder(dividingBy: size.height))
    }

    /// Returns the remainder of this size divided by the given value using truncating division.
    /// - Parameter value: The value to use when dividing this size.
    /// - Returns: The remainder of this size divided by `value` using truncating division.
    ///
    /// For values `width` and `value` and their truncated integer quotient `qₓ`, the retained remainder `rₓ`
    /// satisfies `width == value * qₓ + rₓ`; the same holds true for `height`, `qᵧ`, and `rᵧ`.
    func truncatingRemainder(dividingBy value: CGFloat) -> Self {
        Self(width: width.truncatingRemainder(dividingBy: value),
             height: height.truncatingRemainder(dividingBy: value))
    }

    /// Compare two sizes for near equality.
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

    /// Whether this size is finite.
    var isFinite: Bool {
        width.isFinite && height.isFinite
    }
}
