//
//  DungeonView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit
import SwiftUI

struct DungeonView: NSViewRepresentable {
    @Binding var dungeon: Dungeon
    @Binding var camera: Camera

    let editor: Editor?
    let insets: EdgeInsets?

    func makeCoordinator() -> Coordinator {
        Coordinator(camera: $camera)
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        print("🪟 makeNSView")

        let coordinator = context.coordinator
        coordinator.editor = editor

        let nsView = DungeonSceneView()
        nsView.viewDelegate = coordinator

        let scene = DungeonScene(dungeon: dungeon)
        scene.sceneDelegate = coordinator

        nsView.presentScene(scene)

        nsView.showsFPS = true
        nsView.showsDrawCount = true
        nsView.showsNodeCount = true

        return nsView
    }

    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
        // This function is called every time any observable property accessed by this function is changed.
        print("🪟 updateNSView")

        let coordinator = context.coordinator
        coordinator.editor = editor

        if nsView.scene.dungeon !== dungeon {
            print("💾 Dungeon Changed!")

            let scene = DungeonScene(dungeon: dungeon)
            scene.sceneDelegate = coordinator

            nsView.presentScene(scene)
        }
        let scene = nsView.scene

        // Update the insets we receive from SwiftUI.
        // This ensures updateNSView() is called if they change again.
        scene.didChangeInsets(insets.map { NSDirectionalEdgeInsets($0) } ?? .zero)

        // Update the scene camera from SwiftUI.
        scene.setCamera(position: camera.position,
                        scale: camera.scale,
                        zRotation: camera.zRotation)

        // Perform editor commands before updating the scene so results are included.
        coordinator.setTool(editor?.tool, in: scene)

        // Update the scene to reflect any model changes.
        scene.updateScene()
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
    class Coordinator: DungeonSceneDelegate, DungeonSceneViewDelegate {
        @Binding var camera: Camera

        var editor: Editor?

        var currentTool: Editor.Tool?

        init(camera: Binding<Camera>) {
            _camera = camera
        }

        func cameraDidChange(position: CGPoint, scale: CGSize, zRotation: CGFloat) {
            Task {
                // Update camera values through the @Binding, we can't check against existing values though
                // because it doesn't receive updates.
                camera.position = position
                camera.scale = scale
                camera.zRotation = zRotation
            }
        }

        func viewDidChange(fittedPosition: CGPoint, fittedScale: CGSize, actualSizeScale: CGSize) {
            Task {
                // Update camera values through the @Binding, we can't check against existing values though
                // because it doesn't receive updates.
                camera.fittedPosition = fittedPosition
                camera.fittedScale = fittedScale
                camera.actualSizeScale = actualSizeScale
            }
        }

        func shouldSetTool(_ tool: Editor.Tool) {
            editor?.tool = tool
        }

        func setTool(_ tool: Editor.Tool?, in scene: DungeonScene) {
            guard tool != currentTool else { return }

            switch tool {
            case .hand: scene.setTool(HandTool())
            case .grid: scene.setTool(GridTool())
            default: scene.setTool(nil)
            }

            currentTool = tool
        }
    }
}
