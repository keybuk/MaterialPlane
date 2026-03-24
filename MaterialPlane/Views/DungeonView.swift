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

    let role: Dungeon.Role
    let url: URL?

    @Binding var selectedTool: Tool

    let insets: EdgeInsets?

    func makeCoordinator() -> Coordinator {
        Coordinator(selectedTool: $selectedTool)
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        print("🪟 makeNSView")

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
        let scene = nsView.scene

        // Update the insets from SwiftUI, ensuring updateNSView() is called if they change again, and that
        // `updateScene()` has the current values.
        if let insets {
            scene.safeAreaInsets = NSDirectionalEdgeInsets(insets)
        }

        // Update the scene camera from the model.
        scene.setCamera(position: dungeon.camera[role].pendingPosition,
                        scale: dungeon.camera[role].pendingScale,
                        zRotation: dungeon.camera[role].pendingRotation)

        // Update the scene from the model.
        scene.updateScene()

        // Update the tool from SwiftUI.
        nsView.setTool(selectedTool)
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
        @Binding var selectedTool: Tool

        init(selectedTool: Binding<Tool>) {
            _selectedTool = selectedTool
        }

        func shouldSetTool(_ tool: Tool) {
            selectedTool = tool
        }
    }
}
