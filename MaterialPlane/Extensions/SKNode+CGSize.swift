//
//  SKNode+CGSize.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/3/26.
//

import SpriteKit

extension SKNode {
    /// Converts a size from the coordinate system of another node in the node tree to the coordinate system of this
    /// node.
    ///
    /// - Parameters:
    ///   - size: A size in the other node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same size converted to this node’s coordinate system.
    ///
    /// Only the relative scale is taken into account when converting a size, not rotation.
    func convert(_ size: CGSize, from node: SKNode) -> CGSize {
        var size = size
        var ancestor = self
        while !node.inParentHierarchy(ancestor) {
            size = size / ancestor.scale

            guard let parent = ancestor.parent else { break }
            ancestor = parent
        }

        var node = node
        while node != ancestor {
            size = size * node.scale

            guard let parent = node.parent else { break }
            node = parent
        }

        return size
    }

    /// Converts a size in this node’s coordinate system to the coordinate system of another node in the node tree.
    ///
    /// - Parameters:
    ///   - rect: A size in this node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same size converted to the other node’s coordinate system.
    ///
    /// Only the relative scale is taken into account when converting a size, not rotation.
    func convert(_ size: CGSize, to node: SKNode) -> CGSize {
        node.convert(size, from: self)
    }
}
