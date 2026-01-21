//
//  HandTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import SpriteKit

/// Tool that allows pans around the scene using the left mouse button.
struct HandTool: Tool {
    private var lastMouseLocation: CGPoint = .zero

    mutating func mouseDown(in scene: DungeonScene, with event: NSEvent) {
        guard let camera = scene.camera else { return }

        lastMouseLocation = event.location(in: camera)
    }

    mutating func mouseDragged(in scene: DungeonScene, with event: NSEvent) {
        guard let camera = scene.camera else { return }

        // The delta of movement since the last event in the camera's co-ordinate space, converted to a scene
        // coordinate, gives the correct new location for the camera.
        let currentMouseLocation = event.location(in: camera)
        let delta = lastMouseLocation - currentMouseLocation

        scene.setCamera(position: scene.convert(.zero + delta, from: camera),
                        coalesceUpdates: true)

        lastMouseLocation = currentMouseLocation
    }
}
