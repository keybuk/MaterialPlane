//
//  SKNode+Box.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/14/26.
//

import SpriteKit

extension SKNode {
    /// Projects a rect from the coordinate system of another node in the node tree to the coordinate system of this
    /// node.
    ///
    /// - Parameters:
    ///   - rect: A rect in the other node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The rect projected to this node's coordinate system.
    ///
    /// The returned ``Box`` has an ``anchor`` of the other node's zero point in the coordinate system of this
    /// node, with ``bounds`` relative to that point and an ``origin`` and ``size`` in the coordinate system
    /// of this node, rotated around ``anchor`` by ``zRotation`` relative to this node.
    func project(_ rect: CGRect, from node: SKNode) -> Box {
        var node = node
        var box = Box(bounds: rect)
        while node !== self, !inParentHierarchy(node) {
            // Coincidentally, node coordinate space transformations are perfectly applied using CGAffineTransform.
            box.anchor = box.anchor.applying(
                CGAffineTransform
                    .identity
                    .translatedBy(x: node.position.x, y: node.position.y)
                    .scaledBy(x: node.scale.width, y: node.scale.height)
                    .rotated(by: node.zRotation),
            )

            box.origin *= node.scale
            box.size *= node.scale
            box.zRotation += node.zRotation

            guard let parent = node.parent else { break }
            node = parent
        }

        while node !== self {
            guard let child = node.children
                .filter({ $0 === self || inParentHierarchy($0) })
                .first
            else { break }
            node = child

            // Do everything inverse and in the opposite order.
            box.anchor = box.anchor.applying(
                CGAffineTransform
                    .identity
                    .rotated(by: -node.zRotation)
                    .scaledBy(x: 1 / node.scale.width, y: 1 / node.scale.height)
                    .translatedBy(x: -node.position.x, y: -node.position.y),
            )

            box.origin /= node.scale
            box.size /= node.scale
            box.zRotation -= node.zRotation
        }

        return box
    }

    /// Projects a rect in this node's coordinate system to the coordinate system of another node in the node tree.
    ///
    /// - Parameters:
    ///   - rect: A rect in the this node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The rect projected to the other node's coordinate system.
    ///
    /// The returned ``Box`` has an ``anchor`` of this node's zero point in the coordinate system of the other
    /// node, with ``bounds`` relative to that point and an ``origin`` and ``size`` in the coordinate system
    /// of that node, rotated around ``anchor`` by ``zRotation`` relative to that node.
    func project(_ rect: CGRect, to node: SKNode) -> Box {
        node.project(rect, from: self)
    }
}
