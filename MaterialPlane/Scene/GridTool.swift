//
//  GridTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import SpriteKit

/// Tool that rescales and repositions a map so that grid squres on the map match the scene grid.
struct GridTool: Tool {
    var grid: GridNode?
    var lastMouseMovement: CGSize?

    // TODO: hide grid of map we're hovering over while the grid tool is selected but not in use

    mutating func mouseDown(in scene: DungeonScene, with event: NSEvent) {
        // Use the mouse down location in scene space to find the map, but then record the location in that map's
        // space since that's what we'll be drawing on.
        guard let map = scene.map(at: event.location(in: scene)),
              let grid = scene.grid(for: map)
        else { return }

        grid.drawnGrid = CGRect(origin: event.location(in: map), size: .zero)
        grid.draw()

        self.grid = grid
    }

    mutating func mouseDragged(in _: DungeonScene, with event: NSEvent) {
        guard let grid else { return }

        // The total delta of movement since the original event, in the map's co-ordinate space, gives us the
        // desired grid size.
        let currentMouseLocation = event.location(in: grid.node!)
        let mouseMovement = currentMouseLocation - grid.drawnGrid!.origin

        // Save the mouse movement before constraining so we can toggle back and forth with ⌥ without
        // having to wiggle the mouse.
        lastMouseMovement = mouseMovement

        setGridSize(mouseMovement, from: event)
    }

    func setGridSize(_ size: CGSize, from event: NSEvent) {
        guard let grid else { return }

        // Constrain to a square, maintaining direction, unless ⌥ is being held.
        if event.modifierFlags.contains(.option) {
            grid.drawnGrid!.size = size
        } else {
            grid.drawnGrid!.size = size.constrainedToSquare
        }

        grid.draw()
    }

    mutating func mouseUp(in scene: DungeonScene, with _: NSEvent) {
        guard let grid else { return }
        defer { cancel(in: scene) }

        guard let rect = grid.drawnGrid,
              let node = grid.node as? AssetNode,
              let map = node.userData?["map"] as? Map,
              rect.size.minMagnitude > 0
        else {
            return
        }

        // Calculate the ratio of the grid size to the drawn grid size, this gives us the factor to scale the
        // node by. The ratio between the new and old scales is also the amount to scale the camera by.
        map.scale = scene.gridSize / abs(rect.size)
        scene.setCamera(scaleBy: .square((map.scale / node.scale).max))

        // SKShapeNode changes .size when we scale it, but the coordinates are relative to the unscaled size,
        // and we need the actual size to calculate the anchor point.
        let actualSize = node.size / node.scale

        // Our coordinates are relative to the current anchor point, and we don't need to care about that just
        // to choose a new anchor point; but we don't just want any anchor point, we want the one closest to
        // the true center. That keeps maps within a grid square of their center position, stops them drifting
        // around, and makes housekeeping preventing overlap much easier.
        let oldOffset = (node.anchorPoint - CGPoint.center) * actualSize
        let newOffset = (rect.origin + oldOffset).truncatingRemainder(dividingBy: rect.size)

        map.anchorPoint = .center + newOffset / actualSize

        // The amount we need to move the camera is simply the amount we moved the anchor point, converted
        // from node coordinates to scene coordinates, but only after we've scaled it. So update the node
        // first.
        _ = scene.updateMap(map)

        scene.setCamera(moveBy: scene.convert(oldOffset - newOffset, from: node))
    }

    func flagsChanged(in _: DungeonScene, with event: NSEvent) {
        guard let lastMouseMovement else { return }

        setGridSize(lastMouseMovement, from: event)
    }

    mutating func cancel(in _: DungeonScene) {
        grid?.drawnGrid = nil
        grid?.draw()
        grid = nil
    }
}
