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
        assert(id == world.id)
        return world
    }
}
