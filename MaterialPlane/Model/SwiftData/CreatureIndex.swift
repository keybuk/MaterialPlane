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
    var uid: String

    var name: String
    var source: String

    var data: Data

    @Relationship(inverse: \ContentIndex.creatureIndexes)
    var contentIndex: ContentIndex?

    @Relationship(inverse: \BookIndex.creatureIndexes)
    var bookIndex: BookIndex?

    init?(_ creature: Creature) {
        guard let uid = creature.uid,
              let name = creature.name,
              let source = creature.source
        else {
            print("Creature is missing name or source")
            return nil
        }

        self.uid = uid
        self.name = name
        self.source = source

        do {
            data = try JSONEncoder().encode(creature)
        } catch {
            print("Creature \(name) (\(source)) could not be encoded: \(error.localizedDescription)")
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
