//
//  Camera.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/17/25.
//

import SpriteKit
import SwiftUI

@Observable
class Camera {
    var cameraNode: SKCameraNode? {
        didSet {
            if let cameraNode {
                position = cameraNode.position
                scale = cameraNode.xScale
            }
        }
    }

    var position: CGPoint = .zero {
        didSet {
            cameraNode?.position = position
        }
    }

    var scale: CGFloat = 1.0 {
        didSet {
            cameraNode?.setScale(scale)
        }
    }
    let scaleFactor: CGFloat = 0.75

    var size: CGSize = .zero

    func move(by delta: CGPoint) {
        // Account for the camera scale to maintain a consistent drag speed.
        let scaledDelta = CGPoint(
            x: delta.x * scale,
            y: delta.y * scale
        )

        position = CGPoint(
            x: position.x - scaledDelta.x,
            y: position.y - scaledDelta.y
        )
    }
}
