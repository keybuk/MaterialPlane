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
    let camera: Camera

    func makeNSView(context: Context) -> DungeonSceneView {
        let scene = DungeonScene()
        scene.dungeon = dungeon

        let view = DungeonSceneView()
        view.presentScene(scene)
        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true

        scene.delegate = view

        view.dungeon = dungeon
        view.camera = camera
        return view
    }

    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
        (nsView.scene as? DungeonScene)?.updateNodes()
    }
}
