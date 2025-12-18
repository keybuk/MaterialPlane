//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import Foundation

struct Dungeon {
    typealias ID = UUID

    var id: ID

    static let world = Dungeon(id: UUID())

    static func from(id: UUID) -> Dungeon {
        if id != world.id {
            print("Dungeon \(id) came from different world")
        }
        return world
    }
}
