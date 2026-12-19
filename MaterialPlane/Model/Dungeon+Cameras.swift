//
//  Dungeon+Cameras.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/30/26.
//

import Foundation

extension Dungeon {
    /// Cameras of a dungeon, one for each role.
    struct Cameras {
        /// Camera of the Dungeon Master view.
        var dungeonMaster = Camera()

        /// Camera of the Player view.
        var player = Camera()

        /// Accesses the camera for a role.
        /// - Parameter role: Role of the view the camera is for.
        subscript(_ role: Role) -> Camera {
            get {
                switch role {
                case .dungeonMaster: dungeonMaster
                case .player: player
                }
            }
            set {
                switch role {
                case .dungeonMaster: dungeonMaster = newValue
                case .player: player = newValue
                }
            }
        }

        /// Update a camera in place.
        /// - Parameters:
        ///   - role: Role of the view the camera is for.
        ///   - body: A function that performs an in-place mutation on the camera.
        /// - Returns: The camera before it was updated.
        /// - Throws: The error thrown by `body`.
        @discardableResult
        mutating func update<E>(_ role: Role,
                                with body: (inout Camera) throws(E) -> Void)
            throws(E) -> Camera
        {
            let oldCamera = self[role]
            try body(&self[role])
            return oldCamera
        }
    }
}

extension Dungeon.Cameras: Codable {}
