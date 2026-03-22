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
            fileWrapper: creature.tokenFileWrapper,
        )
    }
}
