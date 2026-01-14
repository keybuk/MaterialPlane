//
//  SKNode+Snap.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/13/26.
//

import SpriteKit

extension SKNode {
    /// Snaps a point in this node's coordinate system to a grid.
    /// - Parameters:
    ///   - point: A point in this node's coordinate system.
    ///   - gridSize: The size of grid to snao to.
    /// - Returns: The nearest grid intersection point in this node's coordinate system.
    func snap(_ point: CGPoint, to gridSize: CGSize) -> CGPoint {
        CGPoint(x: point.x.rounded(toMultipleOf: gridSize.width),
                y: point.y.rounded(toMultipleOf: gridSize.height))
    }
}
