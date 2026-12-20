//
//  CGPoint+Unit.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import CoreGraphics

extension CGPoint {
    /// CGPoint representing the bottom left corner in unit coordinates.
    static let bottomLeft = CGPoint(x: 0, y: 0)

    /// CGPoint representing the bottom right corner in unit coordinates.
    static let bottomRight = CGPoint(x: 1, y: 0)

    /// CGPoint representing the center in unit coordinates.
    static let center = CGPoint(x: 0.5, y: 0.5)

    /// CGPoint representing the top left corner in unit coordinates.
    static let topLeft = CGPoint(x: 0, y: 1)

    /// CGPoint representing the top right corner in unit coordinates.
    static let topRight = CGPoint(x: 1, y: 1)
}
