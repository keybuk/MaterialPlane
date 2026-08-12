//
//  CreatureIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/25.
//

import FifthEdition
import Foundation
import SwiftData

@Model
final class CreatureIndex {
    var name: String
    var source: String

    var data: Data

    @Relationship(inverse: \ContentIndex.creatureIndexes)
    var contentIndex: ContentIndex?

    init?(_ creature: Creature) {
        guard !creature.name.isEmpty,
              !creature.source.isEmpty
        else {
            print("Creature is missing name or source")
            return nil
        }

        name = creature.name
        source = creature.source

        do {
            data = try JSONEncoder().encode(creature)
        } catch {
            print("Creature \(creature.name) (\(creature.source)) could not be encoded: \(error.localizedDescription)")
            return nil
        }
    }
}

extension CreatureIndex {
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
