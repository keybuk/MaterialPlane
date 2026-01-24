//
//  CGPoint+Snap.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/13/26.
//

import CoreGraphics

nonisolated extension CGPoint {
    /// Snaps the point to a grid.
    /// - Parameters:
    ///   - gridSize: The size of grid to snao to.
    /// - Returns: The nearest grid intersection point.
    func snapTo(_ gridSize: CGSize) -> Self {
        Self(x: x.rounded(toMultipleOf: gridSize.width),
             y: y.rounded(toMultipleOf: gridSize.height))
    }
}
