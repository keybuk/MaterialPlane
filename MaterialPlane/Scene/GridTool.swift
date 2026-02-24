//
//  GridTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import OrderedCollections
import SpriteKit

/// Tool that rescales and repositions a map so that grid squres on the map match the scene grid.
class GridTool: NSResponder {
    let scene: DungeonScene

    /// Grid node while redrawing the grid.
    private var gridNode: GridNode?

    /// Distance of last event in target node coordinates.
    private var lastMouseMovement: CGSize?

    // TODO: hide grid of map we're hovering over while the grid tool is selected but not in use

    init(scene: DungeonScene) {
        self.scene = scene

        super.init()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        // Use the mouse down location in scene coordinates to find the map, but then record the location in
        // map node coordinates, since that's what we'll be drawing on.
        guard let mapNode = scene.mapNode(at: event.location(in: scene)),
              let gridNode = scene.gridNode(for: mapNode)
        else { return }

        gridNode.rect = CGRect(origin: event.location(in: mapNode), size: .zero)
        gridNode.draw()

        self.gridNode = gridNode
    }

    override func mouseDragged(with event: NSEvent) {
        guard let gridNode else { return }

        // The total delta of movement since the original event, in map node coordinates, gives us the
        // desired grid size.
        let currentMouseLocation = event.location(in: gridNode.node!)
        let mouseMovement = currentMouseLocation - gridNode.rect!.origin

        // Save the mouse movement before constraining so we can toggle back and forth with ⌥ without
        // having to wiggle the mouse.
        lastMouseMovement = mouseMovement

        setGridSize(mouseMovement, from: event)
    }

    func setGridSize(_ size: CGSize, from event: NSEvent) {
        guard let gridNode else { return }

        // Constrain to a square, maintaining direction, unless ⌥ is being held.
        if event.modifierFlags.contains(.option) {
            gridNode.rect!.size = size
        } else {
            gridNode.rect!.size = size.constrainedToSquare
        }

        gridNode.draw()
    }

    override func mouseUp(with event: NSEvent) {
        guard let gridNode else { return }
        defer { mouseCancelled(with: event) }

        guard let node = gridNode.node,
              let map = scene.dungeon.maps[node.mapId],
              let rect = gridNode.rect,
              rect.size.minMagnitude > 0.1
        else { return }

        // Our coordinates are relative to the current anchor point, and we don't need to care about that just
        // to choose a new anchor point; but we don't just want any anchor point, we want the one closest to
        // the true center. That keeps maps within a grid square of their center position, stops them drifting
        // around, and makes housekeeping preventing overlap much easier.
        let oldOffset = (node.anchorPoint - CGPoint.center) * node.bounds.size
        let newOffset = (rect.origin + oldOffset).truncatingRemainder(dividingBy: rect.size)

        // The new node scale factor is the ratio of the grid size to the drawn grid size. The new anchorPoint
        // is the new offset from the center, converted to unit coordinates.
        scene.dungeon.scaleMap(map,
                               scale: scene.dungeon.gridSize / abs(rect.size),
                               anchorPoint: .center + newOffset / node.bounds.size)
    }

    override func flagsChanged(with event: NSEvent) {
        guard let lastMouseMovement else { return }

        setGridSize(lastMouseMovement, from: event)
    }

    override func mouseCancelled(with _: NSEvent) {
        gridNode?.rect = nil
        gridNode?.draw()
        gridNode = nil
    }
}
