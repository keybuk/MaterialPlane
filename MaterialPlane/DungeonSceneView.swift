//
//  DungeonSceneView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import SpriteKit

class DungeonSceneView: SKView {
    private var isDragging = false
    private var lastMouseLocation: CGPoint?
    
    override func mouseDown(with event: NSEvent) {
        isDragging = true
        lastMouseLocation = event.locationInWindow
    }
    
    override func mouseDragged(with event: NSEvent) {
        guard isDragging,
              let lastMouseLocation,
              let camera = scene?.camera else { return }

        let currentMouseLocation: CGPoint = event.locationInWindow
        let delta = CGPoint(
            x: currentMouseLocation.x - lastMouseLocation.x,
            y: currentMouseLocation.y - lastMouseLocation.y
        )
        
        let cameraPosition = camera.position
        camera.position = CGPoint(
            x: cameraPosition.x - delta.x,
            y: cameraPosition.y - delta.y
        )
        
        self.lastMouseLocation = currentMouseLocation
    }
    
    override func mouseUp(with event: NSEvent) {
        isDragging = false
        lastMouseLocation = nil
    }
}

