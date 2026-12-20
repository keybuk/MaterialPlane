//
//  CGRect+Bounds.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

extension CGRect {
    /// Creates a rect representing bounds of the given size.
    /// - Parameters:
    ///   - origin: Origin point.
    ///   - size: A size.
    ///   - anchorPoint: Anchor point in unit coordinates.
    /// - Returns: A CGRect with width and height equal to `size` and origin from `origin` based on `anchorPoint`.
    ///
    /// `anchorPoint` is specified in unit coordinates, where the default value of `(0.5, 0.5)` represents a rect
    /// centered around size.
    init(origin: CGPoint = .zero, bounds size: CGSize, anchorPoint: CGPoint = .center) {
        self.init(origin: origin + (.zero + anchorPoint * -size), size: size)
    }

    /// Minimum point of the rect.
    var min: CGPoint {
        CGPoint(x: minX, y: minY)
    }

    /// Midpoint of the rect.
    var mid: CGPoint {
        CGPoint(x: midX, y: midY)
    }

    /// Maximum point of the rect.
    var max: CGPoint {
        CGPoint(x: maxX, y: maxY)
    }
}
