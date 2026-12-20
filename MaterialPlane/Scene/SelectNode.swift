//
//  SelectNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/17/26.
//

import OrderedCollections
import SpriteKit

/// A node that draws a box while selecting.
///
/// This is a UI element attached to the camera node that draws a box for `rect` in scene coordinates.
final class SelectNode: SKShapeNode {
    /// Rectangle of selection box in scene coordinates.
    var rect = CGRect.zero

    /// Nodes within the selection box.
    private var nodes: Set<TokenNode> = []

    /// Keys of tokens within the selection box.
    var keys: OrderedSet<Dungeon.Key> {
        OrderedSet(nodes.map(\.key))
    }

    override init() {
        super.init()

        isAntialiased = false

        lineCap = .square
        lineJoin = .miter
        lineWidth = 2
        miterLimit = 2

        strokeColor = .selection
        fillColor = strokeColor.withAlphaComponent(strokeColor.alphaComponent * 0.5)

        zPosition = DungeonScene.ZPosition.ui.rawValue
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

    /// Bounds from last render, to avoid redrawing the texture unless necessary.
    private var renderedBounds: CGRect = .zero

    // MARK: - Responder

    /// True once the mouse has been dragged sufficient distance to draw the box.
    private var mouseHasMoved = false

    override var isUserInteractionEnabled: Bool {
        get { true }
        set {}
    }

    override func mouseDown(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDown(with:) called while SelectNode not in scene")
        }

        rect.origin = event.location(in: scene)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDragged(with:) called while SelectNode not in scene")
        }

        rect.size = event.location(in: scene) - rect.origin
        mouseHasMoved = mouseHasMoved || rect.size.maxMagnitude >= 1
        guard mouseHasMoved else { return }

        let oldNodes = nodes
        nodes = Set(scene.childNodes(withType: TokenNode.self)
            .filter { rect.contains($0.position) })

        for tokenNode in nodes.symmetricDifference(oldNodes) {
            tokenNode.outlineColor = nodes.contains(tokenNode) ? strokeColor : .clear
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseUp(with:) called while SelectNode not in scene")
        }
        defer { mouseCancelled(with: event) }

        if !mouseHasMoved, let tokenNode = scene.node(at: rect.origin, withType: TokenNode.self) {
            // If the mouse didn't move far enough, select the node where clicked.
            nodes.insert(tokenNode)
        }

        // Update the selection.
        let operation = Operation(modifierFlags: event.modifierFlags)
        let selection = switch operation {
        case .replace: keys
        case .add: scene.dungeon.selection.union(keys)
        case .subtract: scene.dungeon.selection.subtracting(keys)
        }
        scene.dungeon.select(selection)
    }

    override func mouseCancelled(with _: NSEvent) {
        for tokenNode in nodes {
            tokenNode.outlineColor = .clear
        }
    }
}

extension SelectNode: RedrawableNode {
    /// Redraw the node.
    func draw() {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("draw() called while SelectNode not in scene")
        }

        // Remove camera rotation, and draw a box matching the bounds of the selection.
        zRotation = -scene.cameraNode.zRotation

        let bounds = CGRect(origin: convert(rect.origin, from: scene),
                            size: convert(rect.size, from: scene))
        guard bounds != renderedBounds else { return }

        let path = CGMutablePath()
        path.move(to: CGPoint(x: bounds.minX, y: bounds.minY))
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.minY))
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.maxY))
        path.addLine(to: CGPoint(x: bounds.minX, y: bounds.maxY))
        path.addLine(to: CGPoint(x: bounds.minX, y: bounds.minY))
        self.path = path

        renderedBounds = bounds
    }
}

extension SelectNode {
    /// Selection operation.
    enum Operation {
        /// Replace the selection with the selected elements.
        case replace

        /// Add the selected elements to the selection.
        case add

        /// Remove the selected elements from the selection.
        case subtract

        /// Operation from keyboard flags.
        /// - Parameter modifierFlags: Flags that represent key states from an event object.
        init(modifierFlags: NSEvent.ModifierFlags) {
            // Reset the selection, unless ⌘ is held to add to the selection, or ⇧ ⌘ held to subtract.
            self = if modifierFlags.isSuperset(of: [.shift, .command]) {
                .subtract
            } else if modifierFlags.isSuperset(of: [.command]) {
                .add
            } else {
                .replace
            }
        }
    }
}
