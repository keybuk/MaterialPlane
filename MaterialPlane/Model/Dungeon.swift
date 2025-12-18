//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import Foundation

@Observable
class Dungeon {
    typealias ID = UUID

    var id: ID

    static let world = Dungeon(id: UUID())

    init(id: ID) {
        self.id = id
    }

    static func from(id: UUID) -> Dungeon {
        if id != world.id {
            print("Dungeon \(id) came from different world")
        }
        return world
    }

    var mapUrl: URL? = nil
}
