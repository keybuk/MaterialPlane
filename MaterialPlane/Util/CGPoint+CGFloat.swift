//
//  CGPoint+CGFloat.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import Foundation

extension CGPoint {
    /// Creates a point representing a diagonal of equal axes.
    /// - Parameter axis: An axis length.
    /// - Returns: A CGPoint with x and y equal to ``axis``.
    static func diagonal(_ axis: CGFloat) -> CGPoint {
        CGPoint(x: axis, y: axis)
    }
}
