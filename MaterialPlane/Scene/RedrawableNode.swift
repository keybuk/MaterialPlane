//
//  RedrawableNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/15/26.
//

import SpriteKit

/// A node that can be redrawn.
protocol RedrawableNode: SKNode {
    /// Redraw the node.
    func draw()
}
