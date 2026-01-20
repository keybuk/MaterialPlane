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
    let editor: Editor?
    let insets: EdgeInsets?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        print("🪟 makeNSView")

        let coordinator = context.coordinator
        coordinator.editor = editor

        let scene = DungeonScene(dungeon: dungeon)
        scene.sceneDelegate = coordinator

        let nsView = DungeonSceneView()
        nsView.viewDelegate = coordinator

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
        coordinator.setInsets(insets, in: scene)

        // Perform editor commands before updating the scene so results are included.
        coordinator.performEditorCommands(in: scene)
        coordinator.setTool(editor?.tool, in: scene)

        // Update the scene to reflect any model changes.
        coordinator.updateScene(scene)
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
        var editor: Editor?

        var currentInsets: EdgeInsets?
        var currentTool: Editor.Tool?

        func didChangeCamera(isActualSize: Bool, isFitted: Bool) {
            editor?.isActualSize = isActualSize
            editor?.isFitted = isFitted
        }

        func shouldSendCommand(_ command: Editor.Command) {
            editor?.commands.append(command)
        }

        func shouldSetTool(_ tool: Editor.Tool) {
            editor?.tool = tool
        }

        func performEditorCommands(in scene: DungeonScene) {
            guard let editor else { return }

            // FIXME: These could very arguably be Dungeon operations now...
            while !editor.commands.isEmpty {
                switch editor.commands.removeFirst() {
                case .home:
                    scene.setCamera(position: scene.fittedPosition)
                case .zoomIn:
                    scene.setCamera(scaleBy: scene.zoomScaleFactor)
                case .zoomOut:
                    scene.setCamera(scaleBy: .square(1) / scene.zoomScaleFactor)
                case .zoomToFit:
                    scene.setCamera(position: scene.fittedPosition,
                                    scale: scene.fittedScale)
                case .zoomToActualSize:
                    scene.setCamera(scale: scene.dungeon.gridSize / scene.displaySize)
                case .rotateLeft:
                    scene.setCamera(rotateBy: -.pi / 4)
                case .rotateRight:
                    scene.setCamera(rotateBy: .pi / 4)
                }
            }
        }

        func setInsets(_ insets: EdgeInsets?, in scene: DungeonScene) {
            guard insets != currentInsets else { return }

            scene.didChangeInsets(insets.map { NSDirectionalEdgeInsets($0) } ?? NSDirectionalEdgeInsetsZero)

            currentInsets = insets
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

        func updateScene(_ scene: DungeonScene) {
            scene.updateScene()
        }
    }
}
