//
//  DungeonView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit
import SwiftUI

struct DungeonView: NSViewRepresentable {
    let dungeon: Dungeon
    let editor: Editor?
    let insets: EdgeInsets?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        print("🪟 makeNSView")
        let coordinator = context.coordinator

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

        // Update the insets we receive from SwiftUI.
        // This ensures updateNSView() is called if they change again.
        coordinator.setInsets(insets, in: nsView.scene)

        // Perform editor commands before updating the scene so results are included.
        coordinator.performEditorCommands(in: nsView.scene)
        coordinator.setTool(editor?.tool, in: nsView)

        // Update the scene to reflect any model changes.
        coordinator.updateScene(nsView.scene)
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
        var parent: DungeonView

        var currentInsets: EdgeInsets?
        var currentTool: Editor.Tool?

        init(_ parent: DungeonView) {
            self.parent = parent
        }

        func didChangeCamera(isActualSize: Bool, isFitted: Bool) {
            guard let editor = parent.editor else { return }

            editor.isActualSize = isActualSize
            editor.isFitted = isFitted
        }

        func shouldSendCommand(_ command: Editor.Command) {
            guard let editor = parent.editor else { return }

            editor.commands.append(command)
        }

        func shouldSetTool(_ tool: Editor.Tool) {
            guard let editor = parent.editor else { return }

            editor.tool = tool
        }

        func performEditorCommands(in scene: DungeonScene) {
            guard let editor = parent.editor else { return }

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
                    scene.setCamera(scale: scene.gridSize / scene.displaySize)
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

        func setTool(_ tool: Editor.Tool?, in nsView: DungeonSceneView) {
            guard tool != currentTool else { return }

            switch tool {
            case .hand: nsView.setTool(HandTool())
            case .grid: nsView.setTool(GridTool())
            default: nsView.setTool(nil)
            }

            currentTool = tool
        }

        func updateScene(_ scene: DungeonScene) {
            scene.updateScene()
        }
    }
}
