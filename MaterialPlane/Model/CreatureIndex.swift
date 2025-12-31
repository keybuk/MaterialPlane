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

    @Transient
    var creature: Creature {
        get {
            do {
                return try JSONDecoder().decode(Creature.self, from: data)
            } catch let error {
                fatalError("Creature \(name) (\(source)) could not be decoded from CreatureIndex: \(error)")
            }
        }
        set {
            do {
                data = try JSONEncoder().encode(newValue)
            } catch let error {
                fatalError("Creature \(name) (\(source)) could not be encoded into CreatureIndex: \(error)")
            }
        }
    }

    init?(_ creature: Creature) {
        guard let uid = creature.uid,
              let name = creature.name,
              let source = creature.source,
              let data = try? JSONEncoder().encode(creature)
            else { return nil }

        self.uid = uid
        self.name = name
        self.source = source

        self.data = data
    }
}
