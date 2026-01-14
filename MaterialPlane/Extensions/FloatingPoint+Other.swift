//
//  FloatingPoint+Other.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/26.
//

import Foundation

// Simplified version of SE-0259
extension FloatingPoint {
    @inlinable
    func isAlmostEqual(to other: Self,
                       tolerance: Self = Self.ulpOfOne.squareRoot())
        -> Bool
    {
        // This should eventually be rewritten to use a scaling facility to be
        // defined on FloatingPoint suitable for hypot and scaled sums, but the
        // following is good enough to be useful for now.
        let scale = max(abs(self), abs(other), .leastNormalMagnitude)
        return abs(self - other) < scale * tolerance
    }

    /// Returns this value rounded to a nearest multiple using the specified rounding rule.
    /// - Parameters:
    ///   - multiple: Multiple to round to.
    ///   - rule: The rounding rule to use.
    /// - Returns: The integral value rounded to the nearest multiple of ``multiple`` using ``rule``.
    @inlinable
    func rounded(toMultipleOf multiple: Self, rule: FloatingPointRoundingRule = .toNearestOrAwayFromZero) -> Self {
        (self / multiple).rounded(rule) * multiple
    }
}
