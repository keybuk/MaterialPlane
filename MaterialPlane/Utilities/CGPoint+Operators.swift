//
//  CGPoint+Operators.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

nonisolated extension CGPoint {
    static prefix func - (point: Self) -> Self {
        Self(x: -point.x, y: -point.y)
    }

    static func + (lhs: Self, rhs: Self) -> CGSize {
        CGSize(width: lhs.x + rhs.x, height: lhs.y + rhs.y)
    }

    static func - (lhs: Self, rhs: Self) -> CGSize {
        CGSize(width: lhs.x - rhs.x, height: lhs.y - rhs.y)
    }

    static func + (point: Self, size: CGSize) -> Self {
        Self(x: point.x + size.width, y: point.y + size.height)
    }

    static func += (point: inout Self, size: CGSize) {
        point.x += size.width
        point.y += size.height
    }

    static func - (point: Self, size: CGSize) -> Self {
        Self(x: point.x - size.width, y: point.y - size.height)
    }

    static func -= (point: inout Self, size: CGSize) {
        point.x -= size.width
        point.y -= size.height
    }

    static func * (point: Self, size: CGSize) -> Self {
        Self(x: point.x * size.width, y: point.y * size.height)
    }

    static func *= (point: inout Self, size: CGSize) {
        point.x *= size.width
        point.y *= size.height
    }

    static func / (point: Self, size: CGSize) -> Self {
        Self(x: point.x / size.width, y: point.y / size.height)
    }

    static func /= (point: inout Self, size: CGSize) {
        point.x /= size.width
        point.y /= size.height
    }
}
