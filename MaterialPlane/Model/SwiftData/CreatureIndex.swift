//
//  CreatureIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/25.
//

import FifthEdition
import Foundation
import OSLog
import SwiftData

/// Creature imported from 5etools content.
@Model
final class CreatureIndex {
    /// Name of the creature.
    var name: String

    /// Source the creature is from.
    var source: String

    /// Creature, encoded as JSON.
    var data: Data

    /// Content the creature was imported from.
    @Relationship(inverse: \ContentIndex.creatureIndexes)
    var contentIndex: ContentIndex?

    /// Create an index for a creature.
    /// - Parameter creature: Creature to index.
    init?(_ creature: Creature) {
        name = creature.name
        source = creature.source

        do {
            data = try JSONEncoder().encode(creature)
        } catch {
            Logger.model.error(
                "Creature \(creature.name) (\(creature.source, privacy: .public)) could not be encoded: \(error.localizedDescription, privacy: .public)",
            )
            return nil
        }
    }
}

extension CreatureIndex {
    /// Creature that is indexed.
    @Transient
    var creature: Creature {
        get {
            do {
                return try JSONDecoder().decode(Creature.self, from: data)
            } catch {
                preconditionFailure(
                    "Creature \(name) (\(source)) could not be decoded from CreatureIndex: \(error.localizedDescription)",
                )
            }
        }
        set {
            do {
                data = try JSONEncoder().encode(newValue)
            } catch {
                preconditionFailure(
                    "Creature \(name) (\(source)) could not be encoded into CreatureIndex: \(error.localizedDescription)",
                )
            }
        }
    }
}
