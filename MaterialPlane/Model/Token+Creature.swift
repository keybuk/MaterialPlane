//
//  Token+Creature.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import FifthEdition
import Foundation

@MainActor
extension Token {
    /// Create a Token from a Creature.
    /// - Parameter creature: Creature to create token from.
    ///
    /// A copy of the creature's token image is staged for the token, so that the token keeps its image once the
    /// source of the creature is removed. The default token image is used if the creature has none, or if it can't be
    /// staged.
    init(forCreature creature: Creature) {
        // The default token image is used in place, and never staged.
        if let tokenURL = creature.tokenURL,
           FileManager.default.fileExists(atPath: tokenURL.filePath),
           let asset = try? Quartermaster.shared.stage(.url(tokenURL))
        {
            self.init(creature: creature, asset: asset)
        } else {
            self.init(creature: creature, asset: .defaultToken)
        }
    }
}
