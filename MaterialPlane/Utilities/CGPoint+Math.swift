//
//  CGPoint+Math.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

extension CGPoint {
    /// Snaps the point to a grid.
    /// - Parameters:
    ///   - gridSize: The size of grid to snap to.
    /// - Returns: The nearest point on the grid.
    func snapTo(_ gridSize: CGSize) -> Self {
        rounded(toMultipleOf: gridSize)
    }

    /// Returns this point rounded to an integral value using the specified rounding rule.
    /// - Parameter rule: The rounding rule to use.
    /// - Returns: The integral point found by rounding using `rule`.
    func rounded(_ rule: FloatingPointRoundingRule) -> Self {
        Self(x: x.rounded(rule),
             y: y.rounded(rule))
    }

    /// Returns this point rounded to a nearest multiple of the given size using the specified rounding rule.
    /// - Parameters:
    ///   - size: Size to round to.
    ///   - rule: The rounding rule to use.
    /// - Returns: The integral size rounded to the nearest multiple of `size` using `rule`.
    func rounded(toMultipleOf size: CGSize,
                 rule: FloatingPointRoundingRule = .toNearestOrAwayFromZero)
        -> Self
    {
        Self(x: x.rounded(toMultipleOf: size.width, rule: rule),
             y: y.rounded(toMultipleOf: size.height, rule: rule))
    }

    /// Returns the remainder of this point divided by the given size using truncating division.
    /// - Parameter size: The size to use when dividing this point.
    /// - Returns: The remainder of this point divided by `size` using truncating division.
    ///
    /// For values `x` and `width` and their truncated integer quotient `qₓ`, the retained remainder `rₓ` satisfies
    /// `x == width * qₓ + rₓ`; the same holds true for `y`, `height`, `qᵧ`, and `rᵧ`.
    func truncatingRemainder(dividingBy size: CGSize) -> CGSize {
        CGSize(width: x.truncatingRemainder(dividingBy: size.width),
               height: y.truncatingRemainder(dividingBy: size.height))
    }

    /// Compare two points for near equality.
    /// - Parameters:
    ///   - other: Point to compare to.
    ///   - tolerance: Tolerance for comparison.
    /// - Returns: `true` if the two point are equal within `tolerance.`
    func isAlmostEqual(to other: Self,
                       tolerance: CGFloat = CGFloat.ulpOfOne.squareRoot())
        -> Bool
    {
        x.isAlmostEqual(to: other.x, tolerance: tolerance)
            && y.isAlmostEqual(to: other.y, tolerance: tolerance)
    }

    /// Whether this point is finite.
    var isFinite: Bool {
        x.isFinite && y.isFinite
    }
}
