//
//  SKNode+Children.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/30/26.
//

import SpriteKit

extension SKNode {
    /// Create a node if a child of its type doesn't exist.
    /// - Parameters:
    ///   - defaultValue: Value to use when creating the node.
    ///   - creation: Run if the node is newly created.
    /// - Returns: Pre-existing or created node.
    func updateNode<Node: SKNode>(default defaultValue: @autoclosure () -> Node,
                                  creation: (Node) -> Void = { _ in })
        -> Node
    {
        if let node = childNode(withType: Node.self) {
            return node
        }

        let node = defaultValue()
        addChild(node)
        creation(node)

        return node
    }

    /// Create a node if it doesn't exist.
    /// - Parameters:
    ///   - name: Name for the node.
    ///   - defaultValue: Value to use when creating the node.
    ///   - creation: Run if the node is newly created
    /// - Returns: Pre-existing or created node.
    func updateNode<Node: SKNode>(withName name: String,
                                  default defaultValue: @autoclosure () -> Node,
                                  creation: (Node) -> Void = { _ in })
        -> Node
    {
        if let node = childNode(withName: name) as? Node {
            return node
        }

        let node = defaultValue()
        node.name = name
        addChild(node)
        creation(node)

        return node
    }

    /// Returns the children of the receiving node that have the given type.
    /// - Parameter type: A node type.
    /// - Returns: An array of the children matching `type`.
    func childNodes<T>(withType _: T.Type) -> [T] {
        children.compactMap { $0 as? T }
    }

    /// Returns the first child of the receiving node that has the given type.
    /// - Parameter type: A node type.
    /// - Returns: The first child matching `type` or `nil`.
    func childNode<T>(withType _: T.Type) -> T? {
        children.first { $0 is T } as? T
    }

    /// Returns an array of all visible descendants of the given type that intersect a point.
    /// - Parameters:
    ///   - point: A point in the node’s coordinate system.
    ///   - _: _ A node type.
    /// - Returns: An array of all `type` objects in the subtree that intersect `point`.
    @available(*, deprecated)
    func nodes<T>(at point: CGPoint, withType _: T.Type) -> [T] {
        nodes(at: point)
            .compactMap { $0 as? T }
    }

    /// Returns the first visible descendant of the given type that intersects a point.
    /// - Parameters:
    ///   - point: A point in the node’s coordinate system.
    ///   - type: A node type.
    /// - Returns: The first `type` object in the subtree that intersect `point` or `nil` if none exists.
    func node<T>(at point: CGPoint, withType _: T.Type) -> T? {
        nodes(at: point)
            .first { $0 is T } as? T
    }
}
