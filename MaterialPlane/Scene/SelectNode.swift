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
class SelectNode: SKShapeNode, RedrawableNode {
    enum Operation {
        case replace
        case toggle
        case add
        case subtract

        init(modifierFlags: NSEvent.ModifierFlags) {
            // Reset the selection unless ⌘ or ⌘ ⇧ are held.
            self = if modifierFlags.isSuperset(of: [.command, .shift]) {
                .subtract
            } else if modifierFlags.isSuperset(of: [.command]) {
                .add
            } else {
                .replace
            }
        }
    }

    /// Rectangle of selection box in scene coordinates.
    private var rect = CGRect.zero

    /// Whether adding to, subtracting from, or replacing the selection.
    private var operation: Operation

    /// True once the mouse has been dragged sufficient distance to draw the box.
    private var drawingBox = false

    init(location: CGPoint, operation: Operation) {
        rect = CGRect(origin: location, size: .zero)
        self.operation = operation

        super.init()

        isAntialiased = false

        lineCap = .square
        lineJoin = .miter
        lineWidth = 2
        miterLimit = 2

        strokeColor = .systemBlue.withAlphaComponent(0.8)
        fillColor = .systemBlue.withAlphaComponent(0.4)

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

    // MARK: - Responder

    // SelectNode implements responder methods but does not set isUserInteractionEnabled, instead these methods
    // are called by SelectTool when active as the default responder. This is because SelectNode is created by
    // SelectTool.mouseDown() itself, meaning SelectTool remains the mouse responder.

    override func mouseDragged(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDragged(with:) called while SelectNode not in scene")
        }

        rect.size = event.location(in: scene) - rect.origin
        if rect.size.maxMagnitude >= 1 {
            drawingBox = true
        }

        guard drawingBox else { return }
        draw()

        // Outline any tokens within the box.
        for tokenNode in scene.childNodes(withType: TokenNode.self) {
            if rect.contains(tokenNode.position) {
                tokenNode.outlineNode?.color = strokeColor
                tokenNode.outlineNode?.isHidden = false
            } else {
                tokenNode.outlineNode?.isHidden = true
            }
        }
    }

    override func mouseUp(with _: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseUp(with:) called while SelectNode not in scene")
        }

        var selection = scene.dungeon.selection
        if operation == .replace {
            selection.removeAll()
        }

        if drawingBox {
            // When drawing a box, select all the tokens within it.
            for tokenNode in scene.childNodes(withType: TokenNode.self) {
                tokenNode.outlineNode?.isHidden = true

                guard rect.contains(tokenNode.position) else { continue }

                switch operation {
                case .subtract:
                    selection.remove(tokenNode.key)
                case .add:
                    selection.append(tokenNode.key)
                case .replace: fallthrough
                case .toggle:
                    if selection.contains(tokenNode.key) {
                        selection.remove(tokenNode.key)
                    } else {
                        selection.append(tokenNode.key)
                    }
                }
            }
        } else if let tokenNode = scene.node(at: rect.origin, withType: TokenNode.self) {
            // If the mouse didn't move far enough to draw a box, select the token where clicked.
            switch operation {
            case .subtract:
                selection.remove(tokenNode.key)
            case .add:
                selection.append(tokenNode.key)
            case .replace: fallthrough
            case .toggle:
                if selection.contains(tokenNode.key) {
                    selection.remove(tokenNode.key)
                } else {
                    selection.append(tokenNode.key)
                }
            }
        }

        scene.dungeon.select(selection)
    }

    override func mouseCancelled(with _: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseCancelled(with:) called while SelectNode not in scene")
        }

        for tokenNode in scene.childNodes(withType: TokenNode.self) {
            tokenNode.outlineNode?.isHidden = true
        }
    }
}
