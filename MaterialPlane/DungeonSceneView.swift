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
        
        // Account for the camera scale to maintain a consistent drag speed.
        let scaledDelta = CGPoint(
            x: delta.x * camera.xScale,
            y: delta.y * camera.yScale
        )

        camera.position = CGPoint(
            x: camera.position.x - scaledDelta.x,
            y: camera.position.y - scaledDelta.y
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
        
        // Account for the camera scale to maintain a consistent drag speed.
        let scaledDelta = CGPoint(
            x: delta.x * camera.xScale,
            y: delta.y * camera.yScale
        )

        camera.position = CGPoint(
            x: camera.position.x - scaledDelta.x,
            y: camera.position.y - scaledDelta.y
        )
    }
    
    // MARK: Trackpad Zooming
    
    override func magnify(with event: NSEvent) {
        guard let camera = scene?.camera else { return }

        // Magnification is a multiplier where positive values mean zoom in and negative values mean zoom out.
        // SpriteKit camera uses a scale where a larger magnification is a smaller camera scale.
        let scaleFactor: CGFloat = 1.0 - event.magnification
        
        camera.setScale(camera.xScale * scaleFactor)
    }
}

