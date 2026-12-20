//
//  FrameNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/15/26.
//

#if DEBUG
import SpriteKit

/// Debugging node that outlines the frame of another node, in its parent's coordinates.
final class FrameNode: SKShapeNode {
    /// Node whose frame is outlined.
    weak var node: SKNode?

    /// Create a frame node.
    /// - Parameters:
    ///   - node: Node whose frame is outlined.
    ///   - color: Color of the outline.
    init(projecting node: SKNode, color: NSColor = .white) {
        self.node = node

        super.init()

        isAntialiased = false
        lineWidth = 4
        strokeColor = color
        zPosition = DungeonScene.ZPosition.debug.rawValue

        debugNode("Center", node: DebugNode(.purple))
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

extension FrameNode: RedrawableNode {
    /// Redraw the node.
    func draw() {
        guard let node else {
            removeFromParent()
            return
        }

        // Project the box into our coordinates to draw the box frame.
        let box = if let node = node as? MapNode {
            project(node.bounds, from: node)
        } else if let node = node as? TokenNode {
            project(node.bounds, from: node)
        } else if let parent = node.parent {
            project(node.frame, from: parent)
        } else {
            Box.zero
        }

        let frame = box.frame
        let path = CGMutablePath()
        path.move(to: CGPoint(x: frame.minX, y: frame.minY))
        path.addLine(to: CGPoint(x: frame.maxX, y: frame.minY))
        path.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY))
        path.addLine(to: CGPoint(x: frame.minX, y: frame.maxY))
        path.addLine(to: CGPoint(x: frame.minX, y: frame.minY))
        self.path = path
    }
}
#endif
