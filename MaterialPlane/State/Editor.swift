//
//  Editor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

/// Shared Dungeon View state between the SpriteKit scene and SwiftUI, and between the SwiftUI App and focused view.
///
///
@Observable
class Editor {
    enum Tool: Hashable {
        case select
        case hand
        case grid
        case measure
        case effect(_ effect: Effect)
        case room
    }

    /// True when the editor reflects a player view.
    let isPlayerView: Bool

    /// Editor tool to be used for the next operation.
    var tool: Tool = .hand

    /// Set to `true` to show the map importer.
    var showMapImporter: Bool = false

    /// Set to `true` to show the player screen bounds on the DM view.
    var showPlayerScreen: Bool = false

    init(isPlayerView: Bool = false) {
        self.isPlayerView = isPlayerView
    }
}
