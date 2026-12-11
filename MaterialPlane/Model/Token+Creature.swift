//
//  Token+Creature.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import FifthEdition
import Foundation

extension Token {
    /// Create a Token from a Creature.
    /// - Parameter creature: Creature to create token from.
    init(forCreature creature: Creature) {
        self.init(
            creature: creature,
            asset: creature.tokenAsset,
        )

        if let average = creature.hitPoints?.average {
            hitPoints = HitPoints(maximum: average)
        }
    }
}

extension Creature.HitPoints {
    /// Average hit points, or `nil` for special hit points that have no average.
    var average: Int? {
        switch self {
        case let .hp(notation, givenAverage): givenAverage ?? notation.average
        case let .unrollable(_, average): average
        case .special: nil
        }
    }
}
