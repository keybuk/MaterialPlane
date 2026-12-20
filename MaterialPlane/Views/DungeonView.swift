//
//  DungeonView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import OSLog
import SpriteKit
import SwiftUI

/// View hosting a ``DungeonSceneView`` in SwiftUI.
struct DungeonView: NSViewRepresentable {
    /// Dungeon to display.
    private let dungeon: Dungeon

    /// Editor for `dungeon`.
    @Binding private var editor: Editor?

    /// Role the view is for.
    private var role: Dungeon.Role {
        if editor != nil {
            .dungeonMaster
        } else {
            .player
        }
    }

    /// Initialize a dungeon view.
    ///
    /// - Parameters:
    ///   - dungeon: Dungeon to display.
    ///   - editor: Editor for `dungeon`.
    init(dungeon: Dungeon, editor: Binding<Editor?> = .constant(nil)) {
        self.dungeon = dungeon
        _editor = editor
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(editor: $editor)
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        let nsView = DungeonSceneView()
        nsView.viewDelegate = context.coordinator

        let scene = DungeonScene(dungeon: dungeon, role: role)
        nsView.presentScene(scene)

        #if DEBUG
        nsView.showsFPS = true
        nsView.showsDrawCount = true
        nsView.showsNodeCount = true
        #endif

        return nsView
    }

    func updateNSView(_ nsView: DungeonSceneView, context _: Context) {
        // This function is called every time any observable property accessed by this function is changed.
        Logger.views.debug("🪟 updateNSView")

        if nsView.scene.dungeon !== dungeon {
            Logger.views.debug("💾 Dungeon changed")

            let scene = DungeonScene(dungeon: dungeon, role: role)
            nsView.presentScene(scene)
        }

        // Update the scene camera from SwiftUI.
        nsView.scene.setCamera(position: dungeon.cameras[role].pendingPosition,
                               scale: dungeon.cameras[role].pendingScale,
                               zRotation: dungeon.cameras[role].pendingRotation)

        // Update the editor from SwiftUI.
        nsView.editor = editor
    }
}

extension DungeonView {
    /// Coordinate between AppKit and SwiftUI.
    ///
    /// `NSViewRepresentable` is a SwiftUI value type, and as such is constantly recreated for each view update;
    /// calling `makeNSView` to create the AppKit class type for the underlying view on the first update, and
    /// `updateNSView` on subsequent view updates where changes are observed.
    ///
    /// This means we can't store properties in `DungeonView`, and can't call methods on it to update SwiftUI; for
    /// that, a special `Coordinator` class is used. It's created before the view, accessible in both `makeNSView`
    /// and `updateNSView`, and since it's a class type, can be used as a delegate by `DungeonScene` to update
    /// bindings and observables.
    class Coordinator {
        /// Editor settings, or `nil` in the Player View.
        @Binding var editor: Editor?

        /// Create a coordinator.
        /// - Parameter editor: Binding to the editor settings.
        init(editor: Binding<Editor?>) {
            _editor = editor
        }
    }
}

extension DungeonView.Coordinator: DungeonSceneViewDelegate {
    /// Set the editor settings.
    /// - Parameters:
    ///   - tool: Editing tool to select, or `nil` for the selection tool.
    ///   - effect: Area of effect to select, or `nil` to keep the current one.
    func setEditor(tool: Editor.Tool? = nil, effect: Effect? = nil) {
        editor?.tool = tool
        if let effect {
            editor?.effect = effect
        }
    }
}
