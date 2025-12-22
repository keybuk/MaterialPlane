//
//  GridNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SpriteKit
import SwiftUI

class GridNode: SKShapeNode {
    override init() {
        super.init()
        setup()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init()
        setup()
    }

    private let subGrid = SKShapeNode()

    private func setup() {
        isAntialiased = false

        subGrid.isAntialiased = false
        subGrid.isHidden = true
        addChild(subGrid)

        update()
    }

    private var renderedSize: CGFloat = 0.0
    private var renderedScale: CGFloat = 0.0

    func update() {
        guard let camera = parent as? SKCameraNode,
              let scene = scene as? DungeonScene else { return }

        // When zooming out too far, snap to the grid logarithmically.
        let scale = max(1.0, floor(camera.xScale))
        let multiple = exp2(floor(log2(scale)))

        // Position the grid by snapping the camera's zero point to the grid.
        position = camera.convert(scene.snapToGrid(.zero, from: camera, multiple: multiple),
                                  from: scene)

        // Invert out the camera's rotation so the grid aligns with the scene.
        zRotation = -camera.zRotation

        // Only redraw the grid if the view size or camera scale changed, otherwise position and rotation is enough.
        let box = max(scene.size.width, scene.size.height)
        if box == renderedSize && camera.xScale == renderedScale { return }

        let length: CGFloat = (2 * box.magnitudeSquared).squareRoot() / 2
        let gridSize = scene.gridSize / camera.xScale

        lineWidth = camera.xScale < 1.0 ? 2.0 / camera.xScale : 2.0
        path = pathForGrid(ofSize: gridSize * multiple, length: length)

        if multiple > 1 {
            subGrid.isAntialiased = false
            subGrid.lineWidth = 1.0
            subGrid.strokeColor = strokeColor.withAlphaComponent(strokeColor.alphaComponent * 0.5)
            subGrid.path = pathForGrid(ofSize: gridSize * multiple / 2, length: length)
            subGrid.isHidden = false
        } else {
            subGrid.isHidden = true
        }

        renderedSize = box
        renderedScale = camera.xScale
    }

    private func pathForGrid(ofSize size: CGFloat, length: CGFloat) -> CGPath {
        let path = CGMutablePath()

        for x in stride(from: 0.0, to: -length, by: -size) {
            path.move(to: CGPoint(x: x, y: -length))
            path.addLine(to: CGPoint(x: x, y: length))
        }
        for x in stride(from: size, to: length, by: size) {
            path.move(to: CGPoint(x: x, y: -length))
            path.addLine(to: CGPoint(x: x, y: length))
        }

        for y in stride(from: 0.0, to: -length, by: -size) {
            path.move(to: CGPoint(x: -length, y: y))
            path.addLine(to: CGPoint(x: length, y: y))
        }
        for y in stride(from: size, to: length, by: size) {
            path.move(to: CGPoint(x: -length, y: y))
            path.addLine(to: CGPoint(x: length, y: y))
        }

        return path
    }
}

