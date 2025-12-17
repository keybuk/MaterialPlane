//
//  DungeonSceneRepresentable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit
import SwiftUI

struct DungeonSceneRepresentable: NSViewRepresentable {
    var camera: Camera

    func makeNSView(context: Context) -> DungeonSceneView {
        let view = DungeonSceneView()
        view.presentScene(DungeonScene())
        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true

        view.camera = camera
        return view
    }

    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
    }
}
