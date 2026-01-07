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
        Coordinator()
    }

    func makeNSView(context: Context) -> DungeonSceneView {
        print("🪟 makeNSView")
        let coordinator = context.coordinator

        let view = DungeonSceneView()
        let scene = DungeonScene(dungeon: dungeon, editor: editor)

        coordinator.scene = scene

        view.presentScene(scene)

        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true

        return view
    }

    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
        // This function is called every time any observable property accessed by this function is changed.
        guard let scene = nsView.scene as? DungeonScene else { return }
        print("🪟 updateNSView")

        let coordinator = context.coordinator

        // Update the insets we receive from SwiftUI.
        // This ensures updateNSView() is called if they change again.
        if let insets {
            scene.updateInsets(insets: NSDirectionalEdgeInsets(insets))
        }

        // Perform editor commands before updating the scene so results are included.
        performEditorCommands(for: scene)

        coordinator.updateTool(editor?.tool)

        scene.updateScene()
    }

    func performEditorCommands(for scene: DungeonScene) {
        guard let editor else { return }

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
        var scene: DungeonScene!

        var tool: Editor.Tool?

        func updateTool(_ newTool: Editor.Tool?) {
            guard tool != newTool else { return }
            print("🔨 \(newTool, default: "(none)")")

            tool = newTool
            switch tool {
            case .hand: scene.tool = HandTool()
            case .grid: scene.tool = GridTool()
            default: scene.tool = nil
            }
        }
    }
}
