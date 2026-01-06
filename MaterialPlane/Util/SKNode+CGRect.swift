//
//  SKNode+CGRect.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/3/26.
//

import SpriteKit

extension SKNode {
    /// Converts a rect from the coordinate system of another node in the node tree to the coordinate system of
    /// this node.
    ///
    /// - Parameters:
    ///   - rect: A rect in the other node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same rect converted to this node’s coordinate system.
    func convert(_ rect: CGRect, from node: SKNode) -> CGRect {
        let origin = convert(rect.origin, from: node)
        let head = convert(rect.origin + rect.size, from: node)

        return CGRect(origin: origin, size: head - origin)
    }

    /// Converts a rect in this node’s coordinate system to the coordinate system of another node in the node tree.
    ///
    /// - Parameters:
    ///   - rect: A rect in this node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same rect converted to the other node’s coordinate system.
    func convert(_ rect: CGRect, to node: SKNode) -> CGRect {
        let origin = convert(rect.origin, to: node)
        let head = convert(rect.origin + rect.size, to: node)

        return CGRect(origin: origin, size: head - origin)
    }
}
