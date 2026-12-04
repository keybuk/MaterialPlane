//
//  Dungeon+State.swift
//  MaterialPlane
//

import CoreGraphics
import Foundation
import OrderedCollections

extension Dungeon {
    /// The values of a dungeon that are saved in `Dungeon.json`.
    ///
    /// A value type so that it can be decoded and encoded away from the main actor.
    struct State: Codable, Sendable {
        /// Size of the grid.
        var gridSize = CGSize.square(50)

        /// Camera position, scale, and rotation for each role.
        var camera = Dungeon.Cameras()

        /// Keys of the selected tokens.
        var selection: OrderedSet<Dungeon.Key> = []
    }
}

extension Dungeon {
    /// The values of the dungeon that are saved in `Dungeon.json`.
    var state: State {
        get {
            State(gridSize: gridSize, camera: camera, selection: selection)
        }
        set {
            gridSize = newValue.gridSize
            camera = newValue.camera
            selection = newValue.selection
        }
    }
}
