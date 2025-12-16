//
//  DungeonScene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit

class DungeonScene: SKScene {
    private var cameraNode: SKCameraNode!

    override func didMove(to view: SKView) {
        // Fill the view, and resize the scene to fill it.
        size = view.frame.size
        scaleMode = .resizeFill

        cameraNode = SKCameraNode()
        addChild(cameraNode)
        camera = cameraNode

        let map = SKSpriteNode(imageNamed: "Map")
        addChild(map)
    }
}
