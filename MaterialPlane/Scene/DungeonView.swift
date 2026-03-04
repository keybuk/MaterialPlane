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
    @Binding var selectedTool: Tool

    let isDungeonMaster: Bool
    let insets: EdgeInsets?

    func makeCoordinator() -> Coordinator {
        Coordinator(camera: $camera, selectedTool: $selectedTool)
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        print("🪟 makeNSView")

        let nsView = DungeonSceneView()
        nsView.viewDelegate = context.coordinator

        let scene = DungeonScene(dungeon: dungeon, isDungeonMaster: isDungeonMaster)
        scene.sceneDelegate = context.coordinator

        nsView.presentScene(scene)

        // Set the initial camera.
        scene.setCamera(position: camera.position,
                        scale: camera.scale,
                        zRotation: camera.zRotation)

        nsView.showsFPS = true
        nsView.showsDrawCount = true
        nsView.showsNodeCount = true

        return nsView
    }

    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
        // This function is called every time any observable property accessed by this function is changed.
        print("🪟 updateNSView")

        if nsView.scene.dungeon !== dungeon {
            print("💾 Dungeon Changed!")

            let scene = DungeonScene(dungeon: dungeon, isDungeonMaster: isDungeonMaster)
            scene.sceneDelegate = context.coordinator

            nsView.presentScene(scene)
        }
        let scene = nsView.scene

        // Update the insets we receive from SwiftUI.
        // This ensures updateNSView() is called if they change again.
        scene.didChangeInsets(insets.map { NSDirectionalEdgeInsets($0) } ?? .zero)

        // Update the scene camera from SwiftUI.
        scene.setCamera(position: camera.pendingPosition,
                        scale: camera.pendingScale,
                        zRotation: camera.pendingZRotation)

        // Update the tool from SwiftUI.
        nsView.setTool(selectedTool)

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
        @Binding var selectedTool: Tool

        init(camera: Binding<Camera>, selectedTool: Binding<Tool>) {
            _camera = camera
            _selectedTool = selectedTool
        }

        func cameraDidChange(position: CGPoint, scale: CGSize, zRotation: CGFloat) {
            Task {
                // Update camera values through the @Binding, we can't check against existing values though
                // because it doesn't receive updates.
                camera.position = position
                camera.pendingPosition = nil
                camera.scale = scale
                camera.pendingScale = nil
                camera.zRotation = zRotation
                camera.pendingZRotation = nil
            }
        }

        func viewDidChange(in scene: DungeonScene) {
            Task {
                // Update camera values through the @Binding, we can't check against existing values though
                // because it doesn't receive updates.
                camera.fittedPosition = scene.fittedPosition
                camera.fittedScale = scene.fittedScale
                camera.selectedPosition = scene.selectedPosition
                camera.selectedScale = scene.selectedScale
                camera.actualSizeScale = scene.actualSizeScale
            }
        }

        func shouldSetTool(_ tool: Tool) {
            selectedTool = tool
        }
    }
}
