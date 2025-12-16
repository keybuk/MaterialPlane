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
    
    // MARK: Mouse Dragging
    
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
        
        camera.position = CGPoint(
            x: camera.position.x - delta.x,
            y: camera.position.y - delta.y
        )
        
        self.lastMouseLocation = currentMouseLocation
    }
    
    override func mouseUp(with event: NSEvent) {
        isDragging = false
        lastMouseLocation = nil
    }
    
    // MARK: Trackpad Scrolling
        
    override func scrollWheel(with event: NSEvent) {
        guard let camera = scene?.camera else { return }

        // Because we're panning, we need to invert the Y delta to give the correct macOS feel.
        let delta = CGPoint(
            x: event.scrollingDeltaX,
            y: -event.scrollingDeltaY
        )
        
        camera.position = CGPoint(
            x: camera.position.x - delta.x,
            y: camera.position.y - delta.y
        )
    }
    
}

