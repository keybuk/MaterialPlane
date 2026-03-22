//
//  CGRect+Bounds.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

nonisolated extension CGPoint {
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

nonisolated extension CGRect {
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

    /// Center point
    var center: CGPoint {
        .zero + (mid - origin)
    }
}
