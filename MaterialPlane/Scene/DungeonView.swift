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
        let scene = DungeonScene(dungeon: dungeon)
        let view = DungeonSceneView(dungeon: dungeon, camera: camera)

        view.presentScene(scene)
        scene.delegate = view

        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true

        return view
    }

    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
        (nsView.scene as? DungeonScene)?.updateNodes()
    }
}
