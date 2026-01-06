//
//  CGPoint+CGPoint.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation

extension CGPoint {
    static prefix func - (point: CGPoint) -> CGPoint {
        CGPoint(x: -point.x, y: -point.y)
    }

    /// Compare two points for near quality.
    /// - Parameters:
    ///   - other: Point to compare to.
    ///   - tolerance: Tolerance for comparison.
    /// - Returns: `true` if the two point are equal within `tolerance.`
    @inlinable
    func isAlmostEqual(to other: CGPoint,
                       tolerance: CGFloat = CGFloat.ulpOfOne.squareRoot())
        -> Bool
    {
        x.isAlmostEqual(to: other.x, tolerance: tolerance)
            && y.isAlmostEqual(to: other.y, tolerance: tolerance)
    }
}
