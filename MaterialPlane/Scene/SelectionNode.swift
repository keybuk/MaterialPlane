//
//  SelectionNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/25/26.
//

import Carbon.HIToolbox.Events
import OrderedCollections
import SpriteKit

/// A node that draws a box with editing controls for the selection
///
/// This is a UI element attached to the camera node that draws a box for the scene's selection.
class SelectionNode: SKShapeNode, RedrawableNode {
    /// Rectangle of selection in scene coordinates.
    var rect = CGRect.zero

    /// Width of the selection border around ``rect` in view coordinates.
    let borderWidth: CGFloat = 2

    /// Location of mouseDown event in scene coordinates.
    private var mouseDownLocation: CGPoint?

    /// Token mouseDown event occurred within.
    private var mouseDownToken: Token?

    /// Distance of last mouseDragged event from ``mouseDownLocation`` in scene coordinates.
    private var lastDragMovement: CGSize?

    override init() {
        super.init()

        isAntialiased = false

        lineCap = .square
        lineJoin = .miter
        lineWidth = 0.5
        miterLimit = 0.5

        strokeColor = .black
        fillColor = .white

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

    /// Bounds from last render, to avoid redrawing the texture unless necessary.
    private var renderedBounds: CGRect = .zero

    func draw() {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("draw() called while SelectionNode not in scene")
        }

        zRotation = -scene.cameraNode.zRotation

        let bounds = CGRect(origin: convert(rect.origin, from: scene),
                            size: convert(rect.size, from: scene))
        guard bounds != renderedBounds else { return }

        // To make sure the white box stands out on all backgrounds, draw it as a filled rectangle
        // with a 0.5 pt (1 true px) black stroke around it.
        let path = CGMutablePath()
        path.move(to: CGPoint(x: bounds.minX + lineWidth, y: bounds.minY + lineWidth))
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.minY + lineWidth))
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.maxY))
        path.addLine(to: CGPoint(x: bounds.minX + lineWidth, y: bounds.maxY))
        path.addLine(to: CGPoint(x: bounds.minX + lineWidth, y: bounds.minY + lineWidth))

        path.move(to: CGPoint(x: bounds.minX - borderWidth, y: bounds.minY - borderWidth))
        path.addLine(to: CGPoint(x: bounds.maxX + borderWidth + lineWidth, y: bounds.minY - borderWidth))
        path.addLine(to: CGPoint(x: bounds.maxX + borderWidth + lineWidth, y: bounds.maxY + borderWidth + lineWidth))
        path.addLine(to: CGPoint(x: bounds.minX - borderWidth, y: bounds.maxY + borderWidth + lineWidth))
        path.addLine(to: CGPoint(x: bounds.minX - borderWidth, y: bounds.minY - borderWidth))

        self.path = path

        renderedBounds = bounds
    }

    // MARK: - Responder

    // SelectionNode implements responder methods but does not set isUserInteractionEnabled, instead these methods
    // are called by SelectTool when active as the default responder. This allows other tools to operate within the
    // selection area while preserving the selection.

    override func mouseDown(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDown(with:) called while SelectionNode not in scene")
        }

        mouseDownLocation = event.location(in: scene)
        mouseDownToken = scene.node(at: mouseDownLocation!, withType: TokenNode.self)
            .flatMap { scene.dungeon.tokens[$0.key] }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseDragged(with:) called while SelectionNode not in scene")
        }
        guard let mouseDownLocation else { return }

        let dragMovement = event.location(in: scene) - mouseDownLocation
        guard lastDragMovement != nil || dragMovement.maxMagnitude >= 1 else { return }

        // Save the mouse movement before constraining so we can toggle back and forth with ⌥ without
        // having to wiggle the mouse.
        lastDragMovement = dragMovement

        dragSelection(by: dragMovement, in: scene, from: event)
    }

    private func snapMovement(_ movement: CGSize, in scene: DungeonScene, from event: NSEvent) -> CGSize {
        // Snap dragging to the grid, unless ⌥ is being held.
        // What we snap to the grid depends on the mouse down location, if on a token we use that token and snap to
        // grid squares, otherwise we use the frame itself and snap it to intersections.
        if event.modifierFlags.contains(.option) {
            movement
        } else if let mouseDownToken {
            (mouseDownToken.position + movement)
                .snapTo(scene.dungeon.gridSize, onto: .square)
                - mouseDownToken.position
        } else {
            (rect.origin + movement)
                .snapTo(scene.dungeon.gridSize, onto: .intersection)
                - rect.origin
        }
    }

    private func dragSelection(by dragMovement: CGSize, in scene: DungeonScene, from event: NSEvent) {
        let movement = snapMovement(dragMovement, in: scene, from: event)

        // Move our position, rather than recalculate the selectedFrame, since the relative position of
        // selected tokens remains unchanged.
        position = .zero + convert(movement, from: scene)

        for key in scene.dungeon.selection {
            guard let token = scene.dungeon.tokens[key],
                  let tokenNode = scene.childNode(withName: key.nodeName) else { continue }

            tokenNode.position = token.position + movement
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseUp(with:) called while SelectionNode not in scene")
        }
        guard let lastDragMovement else { return }

        position = .zero

        scene.dungeon.moveTokens(
            scene.dungeon.selection,
            by: snapMovement(lastDragMovement, in: scene, from: event),
        )

        mouseDownLocation = nil
        self.lastDragMovement = nil
    }

    override func mouseCancelled(with _: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("mouseCancelled(with:) called while SelectionNode not in scene")
        }
        guard lastDragMovement != nil else { return }

        position = .zero

        for key in scene.dungeon.selection {
            guard let token = scene.dungeon.tokens[key],
                  let tokenNode = scene.childNode(withName: key.nodeName) as? TokenNode else { continue }

            tokenNode.position = token.position
        }

        mouseDownLocation = nil
        lastDragMovement = nil
    }

    override func flagsChanged(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("flagsChanged(with:) called while SelectionNode not in scene")
        }
        guard let lastDragMovement else { return }

        dragSelection(by: lastDragMovement, in: scene, from: event)
    }

    override func keyDown(with event: NSEvent) {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("keyDown(with:) called while SelectionNode not in scene")
        }

        let keyCode = Int(event.keyCode)
        let keyModifierFlags = event.keyModifierFlags.subtracting([.capsLock])

        // Arrow keys move selection by grid squares.
        // FIXME: modifiers
        switch keyCode {
        case kVK_LeftArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            scene.dungeon.moveTokens(
                scene.dungeon.selection,
                by: CGSize(width: -scene.dungeon.gridSize.width, height: 0),
            )
        case kVK_RightArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            scene.dungeon.moveTokens(
                scene.dungeon.selection,
                by: CGSize(width: scene.dungeon.gridSize.width, height: 0),
            )
        case kVK_UpArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            scene.dungeon.moveTokens(
                scene.dungeon.selection,
                by: CGSize(width: 0, height: scene.dungeon.gridSize.height),
            )
        case kVK_DownArrow where keyModifierFlags.isSubset(of: [.function, .numericPad]):
            scene.dungeon.moveTokens(
                scene.dungeon.selection,
                by: CGSize(width: 0, height: -scene.dungeon.gridSize.height),
            )
        default: break
        }
    }
}
