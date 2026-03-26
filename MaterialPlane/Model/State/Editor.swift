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
        case effect
        case measure
        case grid
        case room
        case cut
    }

    /// Selected editing tool.
    var tool: Tool?

    /// Selected area of effect.
    var effect = Effect.sphere

    /// Multiple of `Dungeon.gridSize` to use when drawing map grids.
    var gridMultiple: CGFloat = 1
}

extension Editor: Equatable {}

extension FocusedValues {
    @Entry var editor: Binding<Editor>?
}
