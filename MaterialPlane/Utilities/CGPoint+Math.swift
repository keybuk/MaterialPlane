//
//  CGPoint+Math.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

nonisolated extension CGPoint {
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

    /// Compare two points for near quality.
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
