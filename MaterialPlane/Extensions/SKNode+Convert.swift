//
//  SKNode+Convert.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/14/26.
//

import SpriteKit

extension SKNode {
    /// Transformation from this node's coordinate space to its parent.
    var transform: CGAffineTransform {
        // Coincidentally, node coordinate space transformations are perfectly applied using CGAffineTransform.
        CGAffineTransform
            .identity
            .translatedBy(x: position.x, y: position.y)
            .scaledBy(x: scale.width, y: scale.height)
            .rotated(by: zRotation)
    }

    /// Returns the common ancestor of this node and another.
    /// - Parameter nod e: Another node in the same node tree as this node.
    /// - Returns: The common ancestor of this node and ``node`` or ``nil``.
    func ancestor(with node: SKNode) -> SKNode? {
        var ancestor: SKNode? = node
        while let node = ancestor, node !== self, !inParentHierarchy(node) {
            ancestor = node.parent
        }
        return ancestor
    }

    /// Returns the cumulative transformation from another node to this.
    /// - Parameter node: Another node that is a descendent of this node.
    /// - Returns: An affine transform, scale, and float combining those between this node and the other.
    private func transform(from node: SKNode) -> (transform: CGAffineTransform, scale: CGSize, zRotation: CGFloat) {
        var transform = CGAffineTransform.identity
        var scale = CGSize.square(1)
        var zRotation: CGFloat = 0

        var current: SKNode? = node
        while let node = current, node !== self {
            transform = transform.concatenating(node.transform)
            scale *= node.scale
            zRotation += node.zRotation

            current = node.parent
        }

        return (transform, scale, zRotation)
    }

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
        guard let ancestor = ancestor(with: node) else { return size }
        return size * ancestor.transform(from: node).scale / ancestor.transform(from: self).scale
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
        var box = Box(bounds: rect)
        guard let ancestor = ancestor(with: node) else { return box }

        let (nodeTransform, nodeScale, nodeZRotation) = ancestor.transform(from: node)
        let (selfTransform, selfScale, selfZRotation) = ancestor.transform(from: self)

        box.anchor = box.anchor
            .applying(nodeTransform)
            .applying(selfTransform.inverted())

        box.origin *= nodeScale / selfScale
        box.size *= nodeScale / selfScale
        box.zRotation += nodeZRotation - selfZRotation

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
