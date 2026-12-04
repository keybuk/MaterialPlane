//
//  Dungeon+Cameras.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/30/26.
//

import Foundation

extension Dungeon {
    struct Cameras {
        private var cameras: [Role: Camera] = [:]

        subscript(_ role: Role) -> Camera {
            get { cameras[role, default: Camera()] }
            set { cameras[role] = newValue }
        }

        /// Update camera in place.
        /// - Parameters:
        ///   - role: Camera role to update..
        ///   - body: A function that performs an in-place mutation on the camera.
        /// - Returns: The replaced value or `nil` if it does not exist.
        ///
        /// The camera is updated in a task on the main actor to avoid view update conflicts.
        @discardableResult
        mutating func update<E>(_ role: Role,
                                with body: (inout Camera) throws(E) -> Void)
            throws(E) -> Camera?
        {
            try cameras.updateValue(forKey: role, default: Camera(), with: body)
        }
    }
}

extension Dungeon.Cameras: Codable {
    enum CodingKeys: String, CodingKey {
        case dungeonMaster
        case player
    }

    init(from decoder: any Decoder) throws {
        let nested = try decoder.container(keyedBy: CodingKeys.self)
        self[.dungeonMaster] = try nested.decode(Camera.self, forKey: .dungeonMaster)
        self[.player] = try nested.decode(Camera.self, forKey: .player)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self[.dungeonMaster], forKey: .dungeonMaster)
        try container.encode(self[.player], forKey: .player)
    }
}
