//
//  CGRect+Math.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import CoreGraphics

nonisolated extension CGRect {
    /// Compare two rects for near quality.
    /// - Parameters:
    ///   - other: Rect to compare to.
    ///   - tolerance: Tolerance for comparison.
    /// - Returns: `true` if the two rects are equal within `tolerance.`
    func isAlmostEqual(to other: Self,
                       tolerance: CGFloat = CGFloat.ulpOfOne.squareRoot())
        -> Bool
    {
        origin.isAlmostEqual(to: other.origin, tolerance: tolerance)
            && size.isAlmostEqual(to: other.size, tolerance: tolerance)
    }

    /// Whether this rect is finite.
    var isFinite: Bool {
        origin.isFinite && size.isFinite
    }
}
