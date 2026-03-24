//
//  HandTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import SpriteKit

/// Tool that allows pans around the scene using the left mouse button.
class HandTool: NSResponder {
    let scene: DungeonScene

    /// Location of last mouse event in scene coordinates.
    private var lastMouseLocation: CGPoint?

    init(scene: DungeonScene) {
        self.scene = scene

        super.init()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        lastMouseLocation = event.location(in: scene.cameraNode)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let lastMouseLocation else {
            preconditionFailure("mouseDragged(with:) called without mouseDown(with:")
        }

        // The delta of movement since the last event in camera coordinates, converted to scene
        // coordinates, gives the correct new location for the camera.
        let currentMouseLocation = event.location(in: scene.cameraNode)
        let delta = lastMouseLocation - currentMouseLocation

        scene.setCamera(position: scene.convert(.zero + delta, from: scene.cameraNode),
                        coalesceUpdates: true)

        self.lastMouseLocation = currentMouseLocation
    }

    override func mouseUp(with _: NSEvent) {
        precondition(lastMouseLocation != nil, "mouseUp(with:) called without mouseDown(with:")
        lastMouseLocation = nil
    }

    override func mouseCancelled(with _: NSEvent) {
        precondition(lastMouseLocation != nil, "mouseCancelled(with:) called without mouseDown(with:")
        lastMouseLocation = nil
    }
}
