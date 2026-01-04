//
//  GridNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import SpriteKit

/// Rendered grid for playing on.
///
/// To draw grids pixel-aligned, they are user interface elements attached to the camera node and drawn in screen co-ordinates.
///
/// Grids can be associated with another node, to which they then reflect the bounds, adjusted for the camera's position, scale, and rotation.
/// The background grid has no associated node, and instead it's drawn with bounds big enough to fully rotate the camera within, and its position adjusted based on the camera's own position.
class GridNode: SKShapeNode {
    /// Node onto which this grid is overlayed.
    ///
    /// When set, the grid's position and bounds tracks the given node, when unset the grid's position reflects the camera's position.
    var node: SKNode?

    /// Grid rectangle being explicitly drawn by the user.
    ///
    /// When this is set, the grid is not positioned or sized according to the camera, rather this rectangle is used as the explicit first square of the grid.
    /// Ignored if `node` is `nil`.
    var drawnGrid: CGRect?

    /// Default ``strokeColor`` of the background grid.
    static let holodeckColor: NSColor = .yellow

    /// Default ``strokeColor`` for grids overlaying other nodes.
    static let overlayColor = NSColor(deviceWhite: 0.2, alpha: 0.8)

    /// Node used to draw intermediate grid lines when zoomed out.
    private let subGrid = SKShapeNode()

    init(overlaying node: SKNode? = nil) {
        self.node = node

        super.init()

        isAntialiased = false
        strokeColor = node != nil ? Self.overlayColor : Self.holodeckColor

        subGrid.isAntialiased = false
        subGrid.isHidden = true
        subGrid.lineWidth = 1.0
        addChild(subGrid)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // Values from last render, to avoid redrawing the texture unless necessary.
    private var renderedBounds: CGRect = .zero
    private var renderedGridSize: CGSize = .zero
    private var renderedScale: CGFloat = 0.0
    private var renderedStrokeColor: NSColor = .clear

    /// Minimum length in pixels of a grid side.
    ///
    /// Below this threshold we draw a single box rather than the full grid, so as not to overwhelm the scene.
    let minimumGridLength: CGFloat = 25.0

    /// Draw the grid
    ///
    /// Calculates the grid's position, bounds, and drawn grid size and only redraws the texture if those have changed since the last call.
    func draw() {
        guard let scene = scene as? DungeonScene,
              let camera = scene.camera
        else { return }
        print("🔳 draw")

        // Invert out the camera's rotation so the grid aligns with the scene.
        zRotation = -camera.zRotation

        let gridSize: CGSize
        let drawSubGrid: Bool
        if let drawnGrid, let node {
            print("drawnGrid ← \(drawnGrid)")
            // When drawing, convert the origin to camera co-ordinates for a correct screen location.
            // Convert the size to our co-ordinates to remove any rotation.
            position = camera.convert(drawnGrid.origin, from: node)
            gridSize = convert(drawnGrid.size, from: node)

            print("position ← \(position)")
            print("gridSize ← \(gridSize)")

            drawSubGrid = false
        } else {
            if let node {
                print("frame = \(node.frame)")
            }

            // When zooming out, snap to the grid logarithmically.
            let scale = max(1.0, ceil(camera.xScale))
            let multiple = exp2(ceil(log2(scale)))

            // Position the grid by snapping the anchor position of the node, or camera position, to the grid.
            // This gives us a position in scene co-ordinates that we translate to the camera for a correct screen location.
            // Convert the scene reference grid size into our co-ordinates, including any multiple, to remove any rotation.
            position = camera.convert(scene.snapToGrid(.zero, from: node ?? camera, multiple: multiple),
                                      from: scene)
            gridSize = convert(CGSize(width: scene.gridSize.width * multiple,
                                      height: scene.gridSize.height * multiple), from: scene)

            print("position ← \(position)")
            print("gridSize ← \(gridSize)")

            drawSubGrid = multiple > 1
        }

        let bounds: CGRect
        if let node, let parent = node.parent {
            // For overlay grids simply convert the node's frame (specified in its parent co-ordinates) to our own.
            bounds = convert(node.frame, from: parent)
            print("bounds ← \(bounds)")

        } else {
            // For background grid, the camera is always centered in the view, so we render a box large enough to fully rotate the camera within.
            let boundsSize = max(scene.size.width, scene.size.height) * 2.0.squareRoot()

            bounds = CGRect(origin: CGPoint(x: -boundsSize / 2, y: -boundsSize / 2),
                            size: CGSize(width: boundsSize, height: boundsSize))
            print("bounds ← \(bounds)")
        }
        print("")

        // Only redraw the texture on bounds or scale change; or the color.
        if bounds == renderedBounds,
           gridSize == renderedGridSize,
           camera.xScale == renderedScale,
           strokeColor == renderedStrokeColor
        {
            return
        }

        // Draw the grid, adjusting line width based on camera scale.
        // If the grid square would be too small, just draw as a single box, to avoid overwhelming the screen.
        lineWidth = camera.xScale < 1.0 ? 2.0 / camera.xScale : 2.0
        switch min(abs(gridSize.width), abs(gridSize.height)) {
        case minimumGridLength...:
            path = pathForGrid(size: CGSize(width: abs(gridSize.width),
                                            height: abs(gridSize.height)),
                               bounds: bounds)
        case 0.1...:
            path = CGPath(rect: CGRect(origin: .zero, size: gridSize),
                          transform: nil)
        default:
            path = nil
            return
        }

        if drawSubGrid {
            subGrid.isHidden = false
            subGrid.path = pathForGrid(size: gridSize,
                                       bounds: bounds,
                                       offset: CGPoint(x: gridSize.width / 2, y: gridSize.height / 2))
            subGrid.strokeColor = strokeColor.withAlphaComponent(strokeColor.alphaComponent * 0.5)
        } else {
            subGrid.isHidden = true
        }

        renderedBounds = bounds
        renderedGridSize = gridSize
        renderedScale = camera.xScale
        renderedStrokeColor = strokeColor
    }

    /// Path for drawing a grid.
    /// - Parameters:
    ///   - gridSize: Size of each grid square to be drawn.
    ///   - bounds: Bounds that the grid should be drawn within.
    ///   - offset: Offset from zero for the first grid square.
    /// - Returns: CGPath.
    private func pathForGrid(size gridSize: CGSize,
                             bounds: CGRect,
                             offset: CGPoint = .zero) -> CGPath
    {
        let path = CGMutablePath()

        for x in stride(from: offset.x, to: bounds.minX, by: -gridSize.width) {
            path.move(to: CGPoint(x: x, y: bounds.minY))
            path.addLine(to: CGPoint(x: x, y: bounds.maxY))
        }
        for x in stride(
            from: gridSize.width - offset.x,
            to: bounds.maxX,
            by: gridSize.width,
        ) {
            path.move(to: CGPoint(x: x, y: bounds.minY))
            path.addLine(to: CGPoint(x: x, y: bounds.maxY))
        }

        for y in stride(from: offset.y, to: bounds.minY, by: -gridSize.height) {
            path.move(to: CGPoint(x: bounds.minX, y: y))
            path.addLine(to: CGPoint(x: bounds.maxX, y: y))
        }
        for y in stride(from: gridSize.height - offset.y, to: bounds.maxY, by: gridSize.height) {
            path.move(to: CGPoint(x: bounds.minX, y: y))
            path.addLine(to: CGPoint(x: bounds.maxX, y: y))
        }

        return path
    }
}
