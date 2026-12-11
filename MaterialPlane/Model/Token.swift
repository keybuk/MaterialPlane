//
//  Token.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import FifthEdition
import Foundation

struct Token {
    /// Position of the token center point.
    var position = CGPoint.zero

    /// Size of the token.
    var size = CGSize.zero

    /// Rotation of the token (in radians).
    var rotation: CGFloat = 0

    /// Creature stat block.
    var creature: Creature?

    /// Initiative rolled for the token in the current encounter, or `nil` if not yet rolled.
    var initiative: Int?

    /// Current and maximum hit points, or `nil` if the token doesn't track hit points.
    var hitPoints: HitPoints?

    /// Image file for the token.
    var asset: Asset!
}

extension Token {
    /// Current and maximum hit points of a token.
    struct HitPoints {
        /// Current hit points, between zero and ``maximum``.
        var current: Int

        /// Hit point maximum.
        var maximum: Int
    }
}

extension Token.HitPoints {
    /// Create hit points at their maximum.
    /// - Parameter maximum: Hit point maximum.
    init(maximum: Int) {
        self.init(current: maximum, maximum: maximum)
    }

    /// Returns the hit points after taking damage.
    /// - Parameter amount: Amount of damage taken.
    /// - Returns: Hit points with `amount` subtracted from ``current``, to a minimum of zero.
    func damaged(by amount: Int) -> Self {
        Self(current: max(current - amount, 0), maximum: maximum)
    }

    /// Returns the hit points after healing.
    /// - Parameter amount: Amount of healing received.
    /// - Returns: Hit points with `amount` added to ``current``, to a maximum of ``maximum``.
    func healed(by amount: Int) -> Self {
        Self(current: min(current + amount, maximum), maximum: maximum)
    }

    /// Returns the hit points with a new hit point maximum.
    /// - Parameter newMaximum: New hit point maximum.
    /// - Returns: Hit points with ``maximum`` changed and ``current`` changed by the same amount, to a minimum of
    ///   zero.
    func withMaximum(_ newMaximum: Int) -> Self {
        let clampedMaximum = max(newMaximum, 0)
        return Self(current: min(max(current + clampedMaximum - maximum, 0), clampedMaximum), maximum: clampedMaximum)
    }
}

extension Token.HitPoints: Equatable {}

extension Token.HitPoints: Codable {}

extension Token {
    /// Frame that the token fits within.
    var frame: CGRect {
        CGRect(origin: position, bounds: size)
            .rotated(by: rotation)
    }
}

extension Token: Equatable {}
