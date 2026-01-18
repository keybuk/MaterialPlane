//
//  BoundableNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/4/26.
//

import SpriteKit

/// A node from which bounds can be calculated.
///
/// ``SKSpriteNode`` and ``SKVideoNode`` have additional ``size`` and ``anchorPoint`` properties, from which we can
/// derive the bounds in the node's own coordinate space.
protocol BoundableNode: SKNode {
    /// The dimensions of the node in its parent's coordinate space.
    var size: CGSize { get set }

    /// Defines the point in the node's coordinate space that corresponds to the node’s position in its parent's.
    var anchorPoint: CGPoint { get set }
}

extension SKSpriteNode: BoundableNode {}
extension SKVideoNode: BoundableNode {}

extension BoundableNode {
    /// The dimensions of the node in its own coordinate space.
    var actualSize: CGSize { size / scale }

    /// The bounds of the node in its own coordinate space.
    var bounds: CGRect {
        CGRect(bounds: actualSize, anchorPoint: anchorPoint)
    }
}

extension SKNode {
    /// A scaling factor that multiplies the size of the node and its children.
    var scale: CGSize {
        get { CGSize(width: xScale, height: yScale) }
        set { xScale = newValue.width; yScale = newValue.height }
    }
}
