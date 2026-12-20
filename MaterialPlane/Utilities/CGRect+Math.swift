//
//  CGRect+Math.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import CoreGraphics

extension CGRect {
    /// Snaps the mid-point of the rect to a grid.
    /// - Parameter gridSize: The size of the grid to snap to.
    /// - Returns: The nearest point on the grid to this rect's mid-point.
    func snapTo(_ gridSize: CGSize) -> CGPoint {
        // Round size up to gridSize, if an odd number of grid squares is needed, offset snapping to the center.
        let offset = (size / gridSize).rounded(.awayFromZero).truncatingRemainder(dividingBy: 2) * (gridSize / 2)
        return (mid - offset).rounded(toMultipleOf: gridSize) + offset
    }

    /// Compare two rects for near equality.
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
