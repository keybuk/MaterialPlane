//
//  DungeonView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit
import SwiftUI

struct DungeonView: NSViewRepresentable {
    @ObservedObject var dungeon: Dungeon
    @Binding var editor: Editor?
    let url: URL?

    var role: Dungeon.Role {
        if editor != nil {
            .dungeonMaster
        } else {
            .player
        }
    }

    init(dungeon: Dungeon, editor: Binding<Editor?> = .constant(nil), url: URL?) {
        self.dungeon = dungeon
        _editor = editor
        self.url = url
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(editor: $editor)
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        let nsView = DungeonSceneView()
        nsView.viewDelegate = context.coordinator

        let scene = DungeonScene(dungeon: dungeon, role: role, url: url)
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
        print("🪟 updateNSView")

        if nsView.scene.dungeon !== dungeon {
            print("💾 Dungeon changed")

            let scene = DungeonScene(dungeon: dungeon, role: role, url: url)
            nsView.presentScene(scene)
        }
        if nsView.scene.url != url {
            print("🕸️ URL changed")

            nsView.scene.url = url
        }

        // Update the scene camera from SwiftUI.
        nsView.scene.setCamera(position: dungeon.camera[role].pendingPosition,
                               scale: dungeon.camera[role].pendingScale,
                               zRotation: dungeon.camera[role].pendingRotation)

        // Update the editor from SwiftUI.
        nsView.editor = editor

        #if DEBUG
        nsView.isMetalRendererEnabled = dungeon.camera[role].debugOptions[.metalRenderer]
        #endif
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
    class Coordinator: DungeonSceneViewDelegate {
        @Binding var editor: Editor?

        init(editor: Binding<Editor?>) {
            _editor = editor
        }

        func setEditor(tool: Editor.Tool? = nil, effect: Effect? = nil) {
            editor?.tool = tool
            if let effect {
                editor?.effect = effect
            }
        }
    }
}
