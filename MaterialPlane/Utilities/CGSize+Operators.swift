//
//  CGSize+Operators.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import CoreGraphics

extension CGSize {
    /// Negates a size.
    static prefix func - (size: Self) -> Self {
        Self(width: -size.width, height: -size.height)
    }

    /// Adds two sizes.
    static func + (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
    }

    /// Adds two sizes, in place.
    static func += (lhs: inout Self, rhs: Self) {
        lhs.width += rhs.width
        lhs.height += rhs.height
    }

    /// Subtracts one size from another.
    static func - (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width - rhs.width, height: lhs.height - rhs.height)
    }

    /// Subtracts one size from another, in place.
    static func -= (lhs: inout Self, rhs: Self) {
        lhs.width -= rhs.width
        lhs.height -= rhs.height
    }

    /// Multiplies two sizes, width by width and height by height.
    static func * (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width * rhs.width, height: lhs.height * rhs.height)
    }

    /// Multiplies two sizes, width by width and height by height, in place.
    static func *= (lhs: inout Self, rhs: Self) {
        lhs.width *= rhs.width
        lhs.height *= rhs.height
    }

    /// Scales a size by a multiplier.
    static func * (size: Self, multiplier: CGFloat) -> Self {
        Self(width: size.width * multiplier, height: size.height * multiplier)
    }

    /// Scales a size by a multiplier, in place.
    static func *= (size: inout Self, multiplier: CGFloat) {
        size.width *= multiplier
        size.height *= multiplier
    }

    /// Divides one size by another, width by width and height by height.
    static func / (lhs: Self, rhs: Self) -> Self {
        Self(width: lhs.width / rhs.width, height: lhs.height / rhs.height)
    }

    /// Divides one size by another, width by width and height by height, in place.
    static func /= (lhs: inout Self, rhs: Self) {
        lhs.width /= rhs.width
        lhs.height /= rhs.height
    }

    /// Divides a size by a divisor.
    static func / (size: Self, multiplier: CGFloat) -> Self {
        Self(width: size.width / multiplier, height: size.height / multiplier)
    }

    /// Divides a size by a divisor, in place.
    static func /= (size: inout Self, multiplier: CGFloat) {
        size.width /= multiplier
        size.height /= multiplier
    }
}
