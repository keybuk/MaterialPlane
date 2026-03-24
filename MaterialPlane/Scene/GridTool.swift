//
//  GridTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import SpriteKit

/// Tool that rescales and repositions a map so that grid squres on the map match the scene grid.
class GridTool: NSResponder {
    let scene: DungeonScene

    /// Grid node while redrawing the grid.
    private var gridNode: GridNode?

    /// Distance of last event in target node coordinates.
    private var lastMouseMovement: CGSize?

    init(scene: DungeonScene) {
        self.scene = scene

        super.init()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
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
        guard let gridNode else {
            preconditionFailure("mouseDragged(with:) called without mouseDown(with:)")
        }

        // The total delta of movement since the original event, in map node coordinates, gives us the
        // desired grid size.
        let currentMouseLocation = event.location(in: gridNode.node!)
        let mouseMovement = currentMouseLocation - gridNode.rect!.origin

        // Save the mouse movement before constraining so we can toggle back and forth with ⌥ without
        // having to wiggle the mouse.
        lastMouseMovement = mouseMovement

        setGridNode(gridNode, size: mouseMovement, from: event)
    }

    func setGridNode(_ gridNode: GridNode, size: CGSize, from event: NSEvent) {
        // Constrain to a square, maintaining direction, unless ⌥ is being held.
        if event.modifierFlags.contains(.option) {
            gridNode.rect!.size = size
        } else {
            gridNode.rect!.size = size.constrainedToSquare
        }

        gridNode.draw()
    }

    override func mouseUp(with event: NSEvent) {
        guard let gridNode else {
            preconditionFailure("mouseUp(with:) called without mouseDown(with:)")
        }
        defer { mouseCancelled(with: event) }

        guard let node = gridNode.node,
              let rect = gridNode.rect,
              rect.size.minMagnitude > 0.1
        else { return }

        // Our coordinates are relative to the current anchor point, so we need to convert them to source
        // coordinates first.
        let offset = (node.anchorPoint - .center) * node.bounds.size

        scene.dungeon.setMap(node.key, grid: CGRect(origin: rect.origin + offset, size: rect.size))
    }

    override func flagsChanged(with event: NSEvent) {
        guard let gridNode, let lastMouseMovement else { return }

        setGridNode(gridNode, size: lastMouseMovement, from: event)
    }

    override func mouseCancelled(with _: NSEvent) {
        gridNode?.rect = nil
        gridNode?.draw()
        gridNode = nil
    }
}
