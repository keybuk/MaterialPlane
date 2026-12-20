//
//  CGPoint+Operators.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

extension CGPoint {
    /// Negates a point.
    static prefix func - (point: Self) -> Self {
        Self(x: -point.x, y: -point.y)
    }

    /// Adds two points, giving the size of their sum.
    static func + (lhs: Self, rhs: Self) -> CGSize {
        CGSize(width: lhs.x + rhs.x, height: lhs.y + rhs.y)
    }

    /// Subtracts one point from another, giving the size of the offset between them.
    static func - (lhs: Self, rhs: Self) -> CGSize {
        CGSize(width: lhs.x - rhs.x, height: lhs.y - rhs.y)
    }

    /// Offsets a point by a size.
    static func + (point: Self, size: CGSize) -> Self {
        Self(x: point.x + size.width, y: point.y + size.height)
    }

    /// Offsets a point by a size, in place.
    static func += (point: inout Self, size: CGSize) {
        point.x += size.width
        point.y += size.height
    }

    /// Offsets a point by the negation of a size.
    static func - (point: Self, size: CGSize) -> Self {
        Self(x: point.x - size.width, y: point.y - size.height)
    }

    /// Offsets a point by the negation of a size, in place.
    static func -= (point: inout Self, size: CGSize) {
        point.x -= size.width
        point.y -= size.height
    }

    /// Scales a point by a size.
    static func * (point: Self, size: CGSize) -> Self {
        Self(x: point.x * size.width, y: point.y * size.height)
    }

    /// Scales a point by a size, in place.
    static func *= (point: inout Self, size: CGSize) {
        point.x *= size.width
        point.y *= size.height
    }

    /// Divides a point by a size.
    static func / (point: Self, size: CGSize) -> Self {
        Self(x: point.x / size.width, y: point.y / size.height)
    }

    /// Divides a point by a size, in place.
    static func /= (point: inout Self, size: CGSize) {
        point.x /= size.width
        point.y /= size.height
    }
}
