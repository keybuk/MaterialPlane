//
//  CGPoint+Snap.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/13/26.
//

import CoreGraphics

nonisolated extension CGPoint {
    /// Grid point for snapping.
    enum GridSnapPoint {
        /// Snap to grid squares.
        case square

        /// Snap to grid intersections.
        case intersection
    }

    /// Snaps the point to a grid.
    /// - Parameters:
    ///   - gridSize: The size of grid to snap to.
    ///   - snapPoint: Point to snap to.
    /// - Returns: The nearest point on the grid.
    func snapTo(_ gridSize: CGSize, onto snapPoint: GridSnapPoint = .square) -> Self {
        switch snapPoint {
        case .square:
            Self(x: (x - gridSize.width / 2).rounded(toMultipleOf: gridSize.width) + gridSize.width / 2,
                 y: (y - gridSize.height / 2).rounded(toMultipleOf: gridSize.height) + gridSize.height / 2)
        case .intersection:
            Self(x: x.rounded(toMultipleOf: gridSize.width),
                 y: y.rounded(toMultipleOf: gridSize.height))
        }
    }
}
