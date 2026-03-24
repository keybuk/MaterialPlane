//
//  CGSize+Operators.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

nonisolated extension CGSize {
    static prefix func - (size: Self) -> Self {
        Self(width: -size.width, height: -size.height)
    }

    static func + (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
    }

    static func += (lhs: inout Self, rhs: Self) {
        lhs.width += rhs.width
        lhs.height += rhs.height
    }

    static func - (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width - rhs.width, height: lhs.height - rhs.height)
    }

    static func -= (lhs: inout Self, rhs: Self) {
        lhs.width -= rhs.width
        lhs.height -= rhs.height
    }

    static func * (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width * rhs.width, height: lhs.height * rhs.height)
    }

    static func *= (lhs: inout Self, rhs: Self) {
        lhs.width *= rhs.width
        lhs.height *= rhs.height
    }

    static func * (size: Self, multiplier: CGFloat) -> Self {
        Self(width: size.width * multiplier, height: size.height * multiplier)
    }

    static func *= (size: inout Self, multiplier: CGFloat) {
        size.width *= multiplier
        size.height *= multiplier
    }

    static func / (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width / rhs.width, height: lhs.height / rhs.height)
    }

    static func /= (lhs: inout Self, rhs: Self) {
        lhs.width /= rhs.width
        lhs.height /= rhs.height
    }

    static func / (size: Self, multiplier: CGFloat) -> Self {
        Self(width: size.width / multiplier, height: size.height / multiplier)
    }

    static func /= (size: inout Self, multiplier: CGFloat) {
        size.width /= multiplier
        size.height /= multiplier
    }
}
