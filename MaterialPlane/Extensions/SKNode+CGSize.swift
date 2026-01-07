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
    func convert(_ size: CGSize, from node: SKNode) -> CGSize {
        let origin = convert(CGPoint.zero, from: node)
        let head = convert(CGPoint.zero + size, from: node)

        return head - origin
    }

    /// Converts a size in this node’s coordinate system to the coordinate system of another node in the node tree.
    ///
    /// - Parameters:
    ///   - rect: A size in this node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same size converted to the other node’s coordinate system.
    func convert(_ size: CGSize, to node: SKNode) -> CGSize {
        let origin = convert(CGPoint.zero, to: node)
        let head = convert(CGPoint.zero + size, to: node)

        return head - origin
    }
}
