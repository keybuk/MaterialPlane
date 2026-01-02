//
//  GridNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SpriteKit

class GridNode: SKShapeNode {
    var map: SKNode?

    static let holodeckColor: NSColor = .yellow
    static let overlayColor = NSColor(deviceWhite: 0.2, alpha: 0.8)

    private let subGrid = SKShapeNode()

    init(map: SKNode? = nil) {
        self.map = map

        super.init()

        isAntialiased = false

        subGrid.isAntialiased = false
        subGrid.isHidden = true
        subGrid.lineWidth = 1.0
        addChild(subGrid)

        update()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var renderedBounds: CGRect = .zero
    private var renderedScale: CGFloat = 0.0
    private var renderedStrokeColor: NSColor = .clear

    func update() {
        guard let scene = scene as? DungeonScene,
              let camera = scene.camera else { return }

        // When zooming out, snap to the grid logarithmically.
        let scale = max(1.0, ceil(camera.xScale))
        let multiple = exp2(ceil(log2(scale)))

        // Position the grid by snapping the anchor position of the map, or camera position, to the grid.
        position = camera.convert(scene.snapToGrid(.zero, from: map ?? camera, multiple: multiple),
                                  from: scene)

        // Invert out the camera's rotation so the grid aligns with the scene.
        zRotation = -camera.zRotation

        // Calculate the bounds of the grid.
        let bounds: CGRect
        if let map {
            // For maps simply convert the origin from scene co-ordinates to our own, and adjust the width and height by the camera scale.
            bounds = CGRect(origin: convert(map.frame.origin, from: scene),
                            size: CGSize(width: map.frame.size.width / camera.xScale,
                                         height: map.frame.size.height / camera.yScale))
        } else {
            // Camera is always centered in the view. We render a box large enough to fully rotate the camera within.
            let boundsSize = max(scene.size.width, scene.size.height) * 2.0.squareRoot()

            bounds = CGRect(origin: CGPoint(x: -boundsSize / 2, y: -boundsSize / 2),
                            size: CGSize(width: boundsSize, height: boundsSize))
        }

        // Only redraw the texture on bounds or scale change; or the color.
        if (bounds == renderedBounds &&
            camera.xScale == renderedScale &&
            strokeColor == renderedStrokeColor) { return }

        // Draw the grid, adjusting for the camera scale.
        lineWidth = camera.xScale < 1.0 ? 2.0 / camera.xScale : 2.0

        let gridSize = scene.gridSize / camera.xScale * multiple
        path = pathForGrid(size: gridSize, bounds: bounds)

        if multiple > 1 {
            subGrid.path = pathForGrid(size: gridSize, bounds: bounds, offset: gridSize / 2)
            subGrid.strokeColor = strokeColor.withAlphaComponent(strokeColor.alphaComponent * 0.5)
            subGrid.isHidden = false
        } else {
            subGrid.isHidden = true
        }

        renderedBounds = bounds
        renderedScale = camera.xScale
        renderedStrokeColor = strokeColor
    }

    private func pathForGrid(size gridSize: CGFloat, bounds: CGRect, offset: CGFloat = 0) -> CGPath {
        let path = CGMutablePath()

        for x in stride(from: offset, to: bounds.minX, by: -gridSize) {
            path.move(to: CGPoint(x: x, y: bounds.minY))
            path.addLine(to: CGPoint(x: x, y: bounds.maxY))
        }
        for x in stride(from: gridSize - offset, to: bounds.maxX, by: gridSize) {
            path.move(to: CGPoint(x: x, y: bounds.minY))
            path.addLine(to: CGPoint(x: x, y: bounds.maxY))
        }

        for y in stride(from: offset, to: bounds.minY, by: -gridSize) {
            path.move(to: CGPoint(x: bounds.minX, y: y))
            path.addLine(to: CGPoint(x: bounds.maxX, y: y))
        }
        for y in stride(from: gridSize - offset, to: bounds.maxY, by: gridSize) {
            path.move(to: CGPoint(x: bounds.minX, y: y))
            path.addLine(to: CGPoint(x: bounds.maxX, y: y))
        }

        return path
    }

}

