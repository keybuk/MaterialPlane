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
    let viewport: Viewport?
    let editor: Editor?
    let insets: EdgeInsets?

    func makeNSView(context: Context) -> DungeonSceneView {
        let view = DungeonSceneView()
        let scene = DungeonScene(dungeon: dungeon, viewport: viewport, editor: editor)

        view.presentScene(scene)

        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true

        return view
    }

    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
        // This function is called every time any observable property accessed by this function is changed.
        guard let scene = nsView.scene as? DungeonScene else { return }

        scene.updateScene()
        scene.performViewportCommands()
    }
}
