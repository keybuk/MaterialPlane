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
final class SelectionNode: SKShapeNode {
    /// Width of the selection border around ``rect`` in view coordinates.
    static let borderWidth: CGFloat = 2

    /// Rectangle of selection in scene coordinates.
    var rect = CGRect.zero

    override init() {
        super.init()

        isAntialiased = false

        lineCap = .square
        lineJoin = .miter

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
}

extension SelectionNode: RedrawableNode {
    /// Redraw the node.
    func draw() {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("draw() called while SelectionNode not in scene")
        }

        zRotation = -scene.cameraNode.zRotation

        let bounds = CGRect(origin: convert(rect.origin, from: scene),
                            size: convert(rect.size, from: scene))
        guard bounds != renderedBounds else { return }

        // The size in points of a true 1px line varies according to the window's backingScaleFactor.
        let backingScaleFactor = scene.view?.window?.backingScaleFactor ?? 2
        lineWidth = 1.0 / backingScaleFactor
        miterLimit = lineWidth

        // To make sure the white box stands out on all backgrounds, draw it as a filled rectangle with a single pixel
        // stroke. Since the default stroked line centers on the border, so we need to offset it by half the line width
        // to stroke entirely outside the selection box and within the outer border.
        let offset = lineWidth / 2

        let path = CGMutablePath()
        path.move(to: CGPoint(x: bounds.minX - offset, y: bounds.minY - offset))
        path.addLine(to: CGPoint(x: bounds.maxX + offset, y: bounds.minY - offset))
        path.addLine(to: CGPoint(x: bounds.maxX + offset, y: bounds.maxY + offset))
        path.addLine(to: CGPoint(x: bounds.minX - offset, y: bounds.maxY + offset))
        path.addLine(to: CGPoint(x: bounds.minX - offset, y: bounds.minY - offset))

        path.move(to: CGPoint(x: bounds.minX - Self.borderWidth - offset,
                              y: bounds.minY - Self.borderWidth - offset))
        path.addLine(to: CGPoint(x: bounds.maxX + Self.borderWidth + offset,
                                 y: bounds.minY - Self.borderWidth - offset))
        path.addLine(to: CGPoint(x: bounds.maxX + Self.borderWidth + offset,
                                 y: bounds.maxY + Self.borderWidth + offset))
        path.addLine(to: CGPoint(x: bounds.minX - Self.borderWidth - offset,
                                 y: bounds.maxY + Self.borderWidth + offset))
        path.addLine(to: CGPoint(x: bounds.minX - Self.borderWidth - offset,
                                 y: bounds.minY - Self.borderWidth - offset))
        self.path = path

        renderedBounds = bounds
    }
}
