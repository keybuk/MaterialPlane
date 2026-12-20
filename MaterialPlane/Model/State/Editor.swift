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
struct Editor: Equatable {
    /// Selected editing tool.
    var tool: Tool?

    /// Selected area of effect.
    var effect = Effect.sphere
}

extension Editor {
    /// Editing tool, in the order of the toolbar and the Tools menu.
    enum Tool: Hashable {
        case effect
        case measure
        case grid
        case room
    }
}

extension FocusedValues {
    @Entry var editor: Binding<Editor>?
}
