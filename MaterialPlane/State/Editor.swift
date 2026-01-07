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
    /// View commands.
    ///
    /// Because the source of truth of the camera position is held within SpriteKit, it's not possible to do this in a
    /// true SwiftUI way—ie. just have ``isFitted`` be set to `true` when the view should be and is fitted, as we can do
    /// with `.tool`.
    ///
    /// So instead we have SwiftUI queue up commands that are observed by the SpriteKit view, which in turn reports back
    /// the results via properties that SwiftUI can observe.
    enum Command {
        case home
        case zoomIn
        case zoomOut
        case zoomToActualSize
        case zoomToFit
        case rotateLeft
        case rotateRight
    }

    // FIXME: Probably becomes Effect.Type once we have that model.
    enum Effect {
        case cone
        case cube
        case cylinder
        case emanation
        case line
        case lineOfSight
        case sphere
    }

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

    /// Indicates whether the view scale is 1:1.
    ///
    /// Use ``zoomToActualSize()`` to set the view scale to 1:1.
    var isActualSize: Bool = false

    /// Indicates whether the view is fitted to its content.
    ///
    /// Use ``zoomToFit()`` to fit the view to its content.
    var isFitted: Bool = false

    /// Editor tool to be used for the next operation.
    var tool: Tool = .hand

    /// Set to `true` to show the map importer.
    var showMapImporter: Bool = false

    /// Set to `true` to show the player screen bounds on the DM view.
    var showPlayerScreen: Bool = false

    init(isPlayerView: Bool = false) {
        self.isPlayerView = isPlayerView
    }

    // MARK: Commands

    var commands: [Command] = []

    func zoomIn() {
        commands.append(.zoomIn)
    }

    func zoomOut() {
        commands.append(.zoomOut)
    }

    func zoomToActualSize() {
        commands.append(.zoomToActualSize)
    }

    func zoomToFit() {
        commands.append(.zoomToFit)
    }

    func rotateLeft() {
        commands.append(.rotateLeft)
    }

    func rotateRight() {
        commands.append(.rotateRight)
    }
}
