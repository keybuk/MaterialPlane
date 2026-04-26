//
//  SelectionNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/25/26.
//

import SpriteKit

/// A node that draws a box for the selection
///
/// This is a UI element attached to the camera node that draws a box for the scene's selection.
final class SelectionNode: SKShapeNode, RedrawableNode {
    /// Rectangle of selection in scene coordinates.
    var rect = CGRect.zero

    /// Width of the selection border around ``rect` in view coordinates.
    let borderWidth: CGFloat = 2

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

    override var description: String {
        "<\(String(reflecting: type(of: self)))>"
            + super.description.trimmingPrefix("<SKShapeNode>")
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
}
