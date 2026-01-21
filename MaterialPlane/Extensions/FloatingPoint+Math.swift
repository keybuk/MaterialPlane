//
//  FloatingPoint+Math.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/26.
//

import Foundation

nonisolated extension FloatingPoint {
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
    /// - Returns: The integral value rounded to the nearest multiple of ``multiple`` using ``rule``.
    func rounded(toMultipleOf multiple: Self,
                 rule: FloatingPointRoundingRule = .toNearestOrAwayFromZero)
        -> Self
    {
        (self / multiple).rounded(rule) * multiple
    }
}
