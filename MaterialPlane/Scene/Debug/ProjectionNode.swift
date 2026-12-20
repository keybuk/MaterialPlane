//
//  ProjectionNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/15/26.
//

#if DEBUG
import SpriteKit

/// Debugging node that outlines the bounds of another node, rotated to match it.
final class ProjectionNode: SKShapeNode {
    /// Node whose bounds are outlined.
    weak var node: SKNode?

    /// Create a projection node.
    /// - Parameters:
    ///   - node: Node whose bounds are outlined.
    ///   - color: Color of the outline.
    init(projecting node: SKNode, color: NSColor = .white) {
        self.node = node

        super.init()

        isAntialiased = false
        lineWidth = 4
        strokeColor = color
        zPosition = DungeonScene.ZPosition.debug.rawValue

        debugNode("Center", node: DebugNode(.orange))
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var description: String {
        "<\(String(reflecting: type(of: self)))>"
            + super.description.trimmingPrefix("<SKShapeNode>")
    }
}

extension ProjectionNode: RedrawableNode {
    /// Redraw the node.
    func draw() {
        guard let node else {
            removeFromParent()
            return
        }

        // Zero rotation and position before calculating to avoid jitter.
        zRotation = 0
        position = .zero

        // Project the box into our coordinates; use to set our position and rotation, and draw the box bounds.
        let box = if let node = node as? MapNode {
            project(node.bounds, from: node)
        } else if let node = node as? TokenNode {
            project(node.bounds, from: node)
        } else if let parent = node.parent {
            project(node.frame, from: parent)
        } else {
            Box.zero
        }

        position = box.anchor
        zRotation = box.zRotation

        let path = CGMutablePath()
        path.move(to: CGPoint(x: box.minX, y: box.minY))
        path.addLine(to: CGPoint(x: box.maxX, y: box.minY))
        path.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
        path.addLine(to: CGPoint(x: box.minX, y: box.maxY))
        path.addLine(to: CGPoint(x: box.minX, y: box.minY))
        self.path = path
    }
}
#endif
