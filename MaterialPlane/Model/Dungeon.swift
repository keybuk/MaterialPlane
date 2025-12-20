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

    private static var dungeons: [UUID: Dungeon] = [:]

    init() {
        self.id = UUID()
        Self.dungeons[self.id] = self
    }

    static func from(id: UUID) -> Dungeon {
        guard let dungeon = Self.dungeons[id] else {
            // FIXME: This happens because of state restoration, and is where we'd load the Dungeon again.
            print("Dungeon \(id) came from different world")
            return Dungeon()
        }

        return dungeon
    }

    var mapUrl: URL? = nil
}
