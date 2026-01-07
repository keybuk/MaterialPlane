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

        let view = DungeonSceneView()
        view.presentScene(coordinator.scene)

        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true

        return view
    }

    func updateNSView(_: DungeonSceneView, context: Context) {
        // This function is called every time any observable property accessed by this function is changed.
        print("🪟 updateNSView")
        let coordinator = context.coordinator

        // Update the insets we receive from SwiftUI.
        // This ensures updateNSView() is called if they change again.
        coordinator.updateInsets(insets)

        // Perform editor commands before updating the scene so results are included.
        coordinator.performEditorCommands()
        coordinator.updateTool(editor?.tool)

        // Update the scene to reflect any model changes.
        coordinator.updateScene()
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
    class Coordinator: DungeonSceneDelegate {
        var view: DungeonView
        var scene: DungeonScene

        var currentInsets: EdgeInsets?
        var currentTool: Editor.Tool?

        init(_ view: DungeonView) {
            self.view = view

            scene = DungeonScene(dungeon: view.dungeon)
            scene.sceneDelegate = self
        }

        func didChangeCamera(isActualSize: Bool, isFitted: Bool) {
            guard let editor = view.editor else { return }

            editor.isActualSize = isActualSize
            editor.isFitted = isFitted
        }

        func performEditorCommands() {
            guard let editor = view.editor else { return }

            while !editor.commands.isEmpty {
                switch editor.commands.removeFirst() {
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

        func updateInsets(_ insets: EdgeInsets?) {
            guard insets != currentInsets else { return }

            if let insets {
                scene.didChangeInsets(NSDirectionalEdgeInsets(insets))
            }

            currentInsets = insets
        }

        func updateTool(_ tool: Editor.Tool?) {
            guard tool != currentTool else { return }

            switch tool {
            case .hand: scene.setTool(HandTool())
            case .grid: scene.setTool(GridTool())
            default: scene.setTool(nil)
            }

            currentTool = tool
        }

        func updateScene() {
            scene.updateScene()
        }
    }
}
