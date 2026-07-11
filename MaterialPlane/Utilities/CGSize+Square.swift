//
//  CGSize+Square.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

extension CGSize {
    /// Creates a size representing a square of the given size.
    /// - Parameter size: A size.
    /// - Returns: A CGSize with width and height equal to `size`.
    static func square(_ size: CGFloat) -> Self {
        Self(width: size, height: size)
    }

    /// Returns this size constrained to a square aspect ratio, using the axis of smallest magnitude.
    var constrainedToSquare: Self {
        Self(width: width.limitedTo(height),
             height: height.limitedTo(width))
    }

    /// Returns this size expanded to a square aspect ratio, using the axis of largest magnitude.
    var expandedToSquare: Self {
        Self(width: width.extendedTo(height),
             height: height.extendedTo(width))
    }
}
