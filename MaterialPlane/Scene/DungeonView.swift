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

    func makeNSView(context _: Context) -> DungeonSceneView {
        print("🪟 makeNSView")
        let view = DungeonSceneView()
        let scene = DungeonScene(dungeon: dungeon, editor: editor)

        view.presentScene(scene)

        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true

        return view
    }

    func updateNSView(_ nsView: DungeonSceneView, context _: Context) {
        // This function is called every time any observable property accessed by this function is changed.
        guard let scene = nsView.scene as? DungeonScene else { return }
        print("🪟 updateNSView")

        // Update the insets we receive from SwiftUI.
        // This ensures updateNSView() is called if they change again.
        if let insets {
            scene.updateInsets(insets: NSDirectionalEdgeInsets(insets))
        }

        // Perform editor commands before updating the scene so results are included.
        performEditorCommands(for: scene)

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
