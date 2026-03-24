//
//  SKNode+Debug.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/12/26.
//

#if DEBUG
import SpriteKit

extension SKNode {
    @discardableResult
    func debugNode<Node: SKNode>(_ name: String, node makeNode: @autoclosure () -> Node?) -> Node? {
        if let childNode = childNode(withName: name) as? Node {
            return childNode
        } else if let node = makeNode() {
            node.name = name
            addChild(node)
            return node
        }
        return nil
    }
}
#endif
