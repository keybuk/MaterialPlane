//
//  Box.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/14/26.
//

import CoreGraphics

/// Box in a coordinate system.
///
/// Box describes a rectangular shape, drawn from a reference ``anchor`` with bounds of ``bounds``,
/// rotated ``zRotation`` radians around the anchor point.
nonisolated struct Box {
    /// Reference point from which the box is described.
    var anchor = CGPoint.zero

    /// Bounds of the box, relative to ``anchor``.
    var bounds = CGRect.zero

    /// Rotation of the box, around ``anchor``.
    var zRotation: CGFloat = 0

    /// An empty box.
    static let zero = Box()
}

nonisolated extension Box: Codable {}
nonisolated extension Box: Equatable {}

nonisolated extension Box: CustomDebugStringConvertible {
    var debugDescription: String {
        [
            String(describing: anchor),
            String(describing: bounds),
            String(describing: zRotation),
        ].joined(separator: ", ")
    }
}

nonisolated extension Box {
    /// Returns a frame that can fit the box.
    ///
    /// Applies both the ``zRotation`` and translation to ``anchor``.
    var frame: CGRect {
        bounds.applying(
            CGAffineTransform
                .identity
                .translatedBy(x: anchor.x, y: anchor.y)
                .rotated(by: zRotation),
        )
    }
}

nonisolated extension Box {
    /// The origin of the box, relative to ``anchor``.
    var origin: CGPoint {
        get { bounds.origin }
        set { bounds.origin = newValue }
    }

    var minX: CGFloat {
        bounds.minX
    }

    var midX: CGFloat {
        bounds.midX
    }

    var maxX: CGFloat {
        bounds.maxX
    }

    var minY: CGFloat {
        bounds.minY
    }

    var midY: CGFloat {
        bounds.midY
    }

    var maxY: CGFloat {
        bounds.maxY
    }

    /// The size of the box.
    var size: CGSize {
        get { bounds.size }
        set { bounds.size = newValue }
    }

    /// Width of the box.
    var width: CGFloat {
        bounds.width
    }

    /// Height of the box.
    var height: CGFloat {
        bounds.height
    }
}

nonisolated extension Box {
    /// Compare two boxes for near quality.
    /// - Parameters:
    ///   - other: Box to compare to.
    ///   - tolerance: Tolerance for comparison.
    /// - Returns: `true` if the two boxes are equal within `tolerance.`
    func isAlmostEqual(to other: Self,
                       tolerance: CGFloat = CGFloat.ulpOfOne.squareRoot())
        -> Bool
    {
        anchor.isAlmostEqual(to: other.anchor, tolerance: tolerance)
            && bounds.isAlmostEqual(to: other.bounds, tolerance: tolerance)
            && zRotation.isAlmostEqual(to: other.zRotation, tolerance: tolerance)
    }
}
