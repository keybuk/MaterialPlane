//
//  Editor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/31/26.
//

import SwiftUI

/// Editor settings.
///
/// `Editor` is a SwiftUI state value that is used to update `DungeonSceneView`, and return updates performed through a
/// binding in `DungeonView.Coordinator`.
struct Editor {
    enum Tool: Hashable {
        case select
        case hand
        case effect
        case measure
        case grid
        case room
    }

    /// Role for the scene.
    let role: Dungeon.Role

    /// Selected editing tool.
    var tool = Tool.select

    /// Selected area of effect.
    var effect = Effect.sphere
}

extension Editor: Equatable {}

extension FocusedValues {
    @Entry var editor: Binding<Editor>?
}
