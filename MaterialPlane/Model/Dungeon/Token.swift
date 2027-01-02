//
//  Token.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import FifthEdition
import Foundation

/// Token for a creature or object placed in a dungeon.
struct Token: Equatable {
    /// Position of the token center point.
    var position = CGPoint.zero

    /// Size of the token.
    var size = CGSize.zero

    /// Rotation of the token (in radians).
    var rotation: CGFloat = 0

    /// Creature stat block.
    var creature: Creature?

    /// Image file for the token.
    var asset: Asset!
}

extension Token {
    /// Frame that the token fits within.
    var frame: CGRect {
        CGRect(origin: position, bounds: size)
            .rotated(by: rotation)
    }
}
