//
//  SKNode+Point.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/3/26.
//

import SpriteKit

extension SKNode {
    /// Converts a rectangle from the coordinate system of another node in the node tree to the coordinate system of
    /// this node.
    ///
    /// - Parameters:
    ///   - rect: A rectangle in the other node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same rectangle converted to this node’s coordinate system.
    @MainActor
    func convert(_ rect: CGRect, from node: SKNode) -> CGRect {
        let origin = convert(rect.origin, from: node)
        let head = convert(CGPoint(x: rect.origin.x + rect.size.width,
                                   y: rect.origin.y + rect.size.height),
                           from: node)

        return CGRect(origin: origin,
                      size: CGSize(width: head.x - origin.x,
                                   height: head.y - origin.y))
    }

    /// Converts a rectangle in this node’s coordinate system to the coordinate system of another node in the node tree.
    ///
    /// - Parameters:
    ///   - rect: A rectangle in this node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same rectangle converted to the other node’s coordinate system.
    @MainActor
    func convert(_ rect: CGRect, to node: SKNode) -> CGRect {
        let origin = convert(rect.origin, to: node)
        let head = convert(CGPoint(x: rect.origin.x + rect.size.width,
                                   y: rect.origin.y + rect.size.height),
                           to: node)

        return CGRect(origin: origin,
                      size: CGSize(width: head.x - origin.x,
                                   height: head.y - origin.y))
    }

    /// Converts a size from the coordinate system of another node in the node tree to the coordinate system of this
    /// node.
    ///
    /// - Parameters:
    ///   - size: A size in the other node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same size converted to this node’s coordinate system.
    @MainActor
    func convert(_ size: CGSize, from node: SKNode) -> CGSize {
        let origin = convert(CGPoint.zero, from: node)
        let head = convert(CGPoint(x: size.width,
                                   y: size.height),
                           from: node)

        return CGSize(width: head.x - origin.x,
                      height: head.y - origin.y)
    }

    /// Converts a size in this node’s coordinate system to the coordinate system of another node in the node tree.
    ///
    /// - Parameters:
    ///   - rect: A size in this node’s coordinate system.
    ///   - node: Another node in the same node tree as this node.
    /// - Returns: The same size converted to the other node’s coordinate system.
    @MainActor
    func convert(_ size: CGSize, to node: SKNode) -> CGSize {
        let origin = convert(CGPoint.zero, to: node)
        let head = convert(CGPoint(x: size.width,
                                   y: size.height),
                           to: node)

        return CGSize(width: head.x - origin.x,
                      height: head.y - origin.y)
    }
}
