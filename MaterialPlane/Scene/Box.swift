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
struct Box: Equatable {
    /// An empty box.
    static let zero = Box()

    /// Reference point from which the box is described.
    var anchor = CGPoint.zero

    /// Bounds of the box, relative to ``anchor``.
    var bounds = CGRect.zero

    /// Rotation of the box, around ``anchor``.
    var zRotation: CGFloat = 0
}

extension Box: CustomDebugStringConvertible {
    var debugDescription: String {
        [
            String(describing: anchor),
            String(describing: bounds),
            String(describing: zRotation),
        ].joined(separator: ", ")
    }
}

extension Box {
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

extension Box {
    /// The origin of the box, relative to ``anchor``.
    var origin: CGPoint {
        get { bounds.origin }
        set { bounds.origin = newValue }
    }

    /// Smallest x-coordinate of the box, relative to ``anchor``.
    var minX: CGFloat {
        bounds.minX
    }

    /// X-coordinate of the center of the box, relative to ``anchor``.
    var midX: CGFloat {
        bounds.midX
    }

    /// Largest x-coordinate of the box, relative to ``anchor``.
    var maxX: CGFloat {
        bounds.maxX
    }

    /// Smallest y-coordinate of the box, relative to ``anchor``.
    var minY: CGFloat {
        bounds.minY
    }

    /// Y-coordinate of the center of the box, relative to ``anchor``.
    var midY: CGFloat {
        bounds.midY
    }

    /// Largest y-coordinate of the box, relative to ``anchor``.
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

extension Box {
    /// Compare two boxes for near equality.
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
