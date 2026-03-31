//
//  Dungeon+Cameras.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/30/26.
//

import Foundation

extension Dungeon {
    nonisolated struct Cameras {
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
        mutating func update(_ role: Role,
                             with body: (inout Camera) throws -> Void)
            rethrows -> Camera?
        {
            try cameras.updateValue(forKey: role, default: Camera(), with: body)
        }
    }
}
