//
//  DungeonSceneViewRepresentable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit
import SwiftUI

struct DungeonSceneViewRepresentable: NSViewRepresentable {
    func makeNSView(context: Context) -> DungeonSceneView {
        let view = DungeonSceneView()
        view.presentScene(DungeonScene())
        view.showsFPS = true
        view.showsDrawCount = true
        view.showsNodeCount = true
        return view
    }
    
    func updateNSView(_ nsView: DungeonSceneView, context: Context) {
    }
}
