//
//  SKNode+Bounds.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import SpriteKit

extension SKNode {
    /// A scaling factor that multiplies the size of the node and its children.
    var scale: CGSize {
        get { CGSize(width: xScale, height: yScale) }
        set { xScale = newValue.width; yScale = newValue.height }
    }
}

/// A node from which bounds can be calculated.
protocol BoundableNode: SKNode {
    /// The bounds of the node in its own coordinate space.
    var bounds: CGRect { get }
}
