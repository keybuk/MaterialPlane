//
//  GridNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/21/25.
//

import Carbon.HIToolbox.Events
import SpriteKit

/// Rendered grid for playing on.
///
/// To draw grids pixel-aligned, they are user interface elements attached to the camera node and drawn in screen
/// coordinates.
///
/// Grids can be associated with another node, to which they then reflect the bounds, adjusted for the camera's
/// position, scale, and rotation.
///
/// The background grid has no associated node, and instead it's drawn with bounds big enough to fully rotate the camera
/// within, and its position adjusted based on the camera's own position.
final class GridNode: SKShapeNode, RedrawableNode {
    /// Minimum length in pixels of a grid square.
    static let minimumGridLength: CGFloat = 0.1

    /// Minimum length in pixels to draw the complete grid.
    ///
    /// Below this threshold we draw a single box rather than the full grid, so as not to overwhelm the scene.
    static let minimumGridDrawLength: CGFloat = 25

    /// Node onto which this grid is overlayed.
    ///
    /// When set, the grid's position and bounds tracks the given node, when unset the grid's position reflects the
    /// camera's position.
    let mapNode: MapNode?

    /// Grid rectangle being explicitly drawn by the user.
    ///
    /// When this is set, the grid is not positioned or sized according to the camera, rather this rectangle is used as
    /// the explicit first square of the grid.
    ///
    /// Ignored if ``mapNode``  is `nil`.
    var rect: CGRect?

    /// Node used to draw intermediate grid lines when zoomed out.
    private let subGridNode = SKShapeNode()

    init(mapNode: MapNode? = nil) {
        self.mapNode = mapNode

        super.init()

        isAntialiased = false
        if mapNode != nil {
            strokeColor = .mapGrid
            zPosition = DungeonScene.ZPosition.mapGrids.rawValue
        } else {
            strokeColor = .sceneGrid
            zPosition = DungeonScene.ZPosition.grid.rawValue
        }

        subGridNode.name = "subgrid"
        subGridNode.isAntialiased = false
        subGridNode.isHidden = true
        subGridNode.lineWidth = 1
        subGridNode.strokeColor = strokeColor
        subGridNode.alpha = 0.5
        addChild(subGridNode)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var xScale: CGFloat {
        get { 1 }
        set { preconditionFailure("xScale is not writable") }
    }

    override var yScale: CGFloat {
        get { 1 }
        set { preconditionFailure("yScale is not writable") }
    }

    override var description: String {
        "<\(String(reflecting: type(of: self)))>"
            + super.description.trimmingPrefix("<SKShapeNode>")
    }

    // Values from last render, to avoid redrawing the texture unless necessary.
    private var renderedBounds: CGRect = .zero
    private var renderedGridSize: CGSize = .zero
    private var renderedScale: CGSize = .zero

    /// Draw the grid
    ///
    /// Calculates the grid's position, bounds, and drawn grid size and only redraws the texture if those have changed
    /// since the last call.
    func draw() {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("draw() called while GridNode not in scene")
        }

        // Invert out the camera's rotation so the grid aligns with the scene.
        zRotation = -scene.cameraNode.zRotation

        let gridSize: CGSize
        let subGridDivider: CGFloat
        if let mapNode, let rect {
            // When drawing, convert the origin from map coordinates to camera to give our correct positition.
            // Convert the size from map coordinates to our coordinates since we're drawing it.
            position = scene.cameraNode.convert(rect.origin, from: mapNode)
            gridSize = convert(rect.size, from: mapNode)

            subGridDivider = 0
        } else {
            // When zooming out, snap to the grid logarithmically. First we determine if we're zooming out by
            // rounding up the scale and ensuring it's at least 1 (camera scale is less than 1 when zoomed in).
            // Then we find the log2 of that, giving the number of times we could subdivide the grid successfully,
            // round it up, and calculate the exponent to give us the multiple of grid squares that represents.
            let scale = max(1, ceil(scene.cameraNode.scale.max))
            let multiple = exp2(ceil(log2(scale)))

            // Position the grid by snapping the zero (anchor) point of the node (or camera itself) to the grid;
            // translating this position in scene coordinates back to the camera gives our correct position.
            // Convert the scene grid size into our coordinates, including any multiple, since we're drawing it.
            position = scene.cameraNode.convert(
                scene.convert(.zero, from: mapNode ?? scene.cameraNode)
                    .snapTo(scene.dungeon.gridSize * multiple),
                from: scene,
            )
            gridSize = convert(scene.dungeon.gridSize * multiple, from: scene)

            subGridDivider = multiple > 1 ? 2 : 0
        }

        let bounds = if let mapNode {
            // For overlay grids convert the node's bounds to our own coordinates to ignore the camera's rotation.
            // FIXME: If this node is rotated, we need a crop node.
            project(mapNode.bounds, from: mapNode)
                .frame
        } else {
            // For the background grid, the camera is always centered in the view, so use bounds large enough to fully
            // rotate the size of the view within.
            CGRect(bounds: .square(scene.size.max * 2.squareRoot()))
        }

        // Only redraw the texture on bounds or scale change.
        guard bounds != renderedBounds
            || gridSize != renderedGridSize
            || scene.cameraNode.scale != renderedScale
        else {
            return
        }

        print("🔳 draw")
        if let rect { print("rect ← \(rect)") }
        print("position ← \(position)")
        print("gridSize ← \(gridSize)")
        print("bounds ← \(bounds)")

        // Draw the grid, adjusting line width based on camera scale.
        // If the grid square would be too small, just draw as a single box, to avoid overwhelming the screen.
        lineWidth = scene.cameraNode.scale.max < 1 ? 2 / scene.cameraNode.scale.max : 2
        if gridSize.minMagnitude >= Self.minimumGridDrawLength {
            path = pathForGrid(size: abs(gridSize), bounds: bounds)
        } else if gridSize.minMagnitude >= Self.minimumGridLength {
            path = CGPath(rect: CGRect(origin: .zero, size: gridSize),
                          transform: nil)
        } else {
            path = nil
        }

        if subGridDivider != 0 {
            subGridNode.isHidden = false
            subGridNode.path = pathForGrid(size: gridSize, bounds: bounds, offset: gridSize / subGridDivider)
        } else {
            subGridNode.isHidden = true
        }

        renderedBounds = bounds
        renderedGridSize = gridSize
        renderedScale = scene.cameraNode.scale
    }

    /// Path for drawing a grid.
    /// - Parameters:
    ///   - gridSize: Size of each grid square to be drawn.
    ///   - bounds: Bounds that the grid should be drawn within.
    ///   - offset: Offset from zero for the first grid square.
    /// - Returns: CGPath.
    private func pathForGrid(size gridSize: CGSize,
                             bounds: CGRect,
                             offset: CGSize = .zero)
        -> CGPath
    {
        let path = CGMutablePath()

        for x in stride(from: offset.width, to: bounds.minX, by: -gridSize.width) {
            path.move(to: CGPoint(x: x, y: bounds.minY))
            path.addLine(to: CGPoint(x: x, y: bounds.maxY))
        }
        for x in stride(from: gridSize.width - offset.width, to: bounds.maxX, by: gridSize.width) {
            path.move(to: CGPoint(x: x, y: bounds.minY))
            path.addLine(to: CGPoint(x: x, y: bounds.maxY))
        }

        for y in stride(from: offset.height, to: bounds.minY, by: -gridSize.height) {
            path.move(to: CGPoint(x: bounds.minX, y: y))
            path.addLine(to: CGPoint(x: bounds.maxX, y: y))
        }
        for y in stride(from: gridSize.height - offset.height, to: bounds.maxY, by: gridSize.height) {
            path.move(to: CGPoint(x: bounds.minX, y: y))
            path.addLine(to: CGPoint(x: bounds.maxX, y: y))
        }

        return path
    }

    // MARK: - Responder

    /// Distance of last event in target node coordinates.
    private var lastMouseMovement: CGSize?

    /// Number of grid cells the drawn box spans in each dimension.
    ///
    /// The user can drag a box across several whole cells rather than a single one; dividing the box by this count
    /// recovers the size of one cell. Sampling across multiple cells divides any pointing error by the count instead
    /// of extrapolating it across the whole map, which is essential to accurately match a map's pre-existing grid
    /// whose true cell size is often fractional.
    private var cellCount = 1

    override var acceptsFirstResponder: Bool {
        get { true }
        set {}
    }

    override var isUserInteractionEnabled: Bool {
        // FIXME: Shouldn't reach into DungeonSceneView like this.
        get { mapNode != nil && (scene?.view as? DungeonSceneView)?.editor?.tool == .grid }
        set {}
    }

    override func mouseDown(with event: NSEvent) {
        guard let mapNode else { return }

        // Record the location in map node coordinates, since that's what we'll be drawing on.
        rect = CGRect(origin: event.location(in: mapNode), size: .zero)

        // Each drag starts by assuming the box is a single cell.
        cellCount = 1
    }

    override func mouseDragged(with event: NSEvent) {
        guard let mapNode, let rect else { return }

        // The total delta of movement since the original event, in map node coordinates, gives us the
        // desired grid size.
        let currentMouseLocation = event.location(in: mapNode)
        let mouseMovement = currentMouseLocation - rect.origin

        // Save the mouse movement before constraining so we can toggle back and forth with ⌥ without
        // having to wiggle the mouse.
        lastMouseMovement = mouseMovement

        setSize(mouseMovement, from: event)
    }

    private func setSize(_ size: CGSize, from event: NSEvent) {
        // Keep the free aspect ratio the user drew so both edges can be aligned to the map's grid independently for
        // precision. Holding ⌥ locks to a square, squared up to the furthest-dragged axis so the result never rounds
        // down to the shorter, typically undershot, edge.
        let box = event.modifierFlags.contains(.option) ? size.expandedToSquare : size

        // The drawn box can span several cells; divide by the count to give the size of a single cell.
        rect?.size = box / CGFloat(cellCount)
    }

    override func mouseUp(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseUp(with:) called while GridNode not in scene")
        }
        defer { mouseCancelled(with: event) }

        guard let mapNode,
              let rect,
              rect.size.minMagnitude > Self.minimumGridLength
        else { return }

        // Our coordinates are relative to the current anchor point, so we need to convert them to source
        // coordinates first.
        let offset = (mapNode.anchorPoint - .center) * mapNode.bounds.size

        scene.dungeon.setMap(mapNode.key, grid: CGRect(origin: rect.origin + offset, size: rect.size))
    }

    override func mouseCancelled(with _: NSEvent) {
        rect = nil
        lastMouseMovement = nil
    }

    override func flagsChanged(with event: NSEvent) {
        guard let lastMouseMovement else { return }

        setSize(lastMouseMovement, from: event)
    }

    override func keyDown(with event: NSEvent) {
        // Only adjust the cell count while a box is being drawn, so this key event is ignored by every other grid.
        guard let lastMouseMovement else { return }

        switch Int(event.keyCode) {
        case kVK_UpArrow:
            cellCount += 1
        case kVK_DownArrow:
            cellCount = max(1, cellCount - 1)
        default:
            // Number keys 1–9 set the number of cells the box spans directly.
            guard let digit = event.charactersIgnoringModifiers.flatMap(Int.init),
                  (1 ... 9).contains(digit)
            else { return }
            cellCount = digit
        }

        setSize(lastMouseMovement, from: event)
    }
}
