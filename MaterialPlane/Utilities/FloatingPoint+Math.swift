//
//  FloatingPoint+Math.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/26.
//

import Foundation

nonisolated extension FloatingPoint {
    /// Compare two value for near quality.
    /// - Parameters:
    ///   - other: Value to compare to.
    ///   - tolerance: Tolerance for comparison.
    /// - Returns: `true` if the two values are equal within `tolerance.`
    func isAlmostEqual(to other: Self,
                       tolerance: Self = Self.ulpOfOne.squareRoot())
        -> Bool
    {
        abs(self - other) < tolerance
    }

    /// Returns this value rounded to a nearest multiple using the specified rounding rule.
    /// - Parameters:
    ///   - multiple: Multiple to round to.
    ///   - rule: The rounding rule to use.
    /// - Returns: The integral value rounded to the nearest multiple of `multiple` using `rule`.
    func rounded(toMultipleOf multiple: Self,
                 rule: FloatingPointRoundingRule = .toNearestOrAwayFromZero)
        -> Self
    {
        (self / multiple).rounded(rule) * multiple
    }
}
