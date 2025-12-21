//
//  DungeonSceneView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit

class DungeonSceneView: SKView {
    override func presentScene(_ scene: SKScene?) {
        super.presentScene(scene)
    }

    // MARK: Event forwarding

    override func scrollWheel(with event: NSEvent) {
        scene?.scrollWheel(with: event)
    }

    override func magnify(with event: NSEvent) {
        scene?.magnify(with: event)
    }
}
