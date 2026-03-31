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
    func debugNode<Node: SKNode>(_ name: String,
                                 visible: Bool = true,
                                 node makeNode: @autoclosure () -> Node)
        -> Node?
    {
        if let node = childNode(withName: name) as? Node {
            if !visible {
                node.removeFromParent()
                return nil
            }

            return node
        } else if !visible {
            return nil
        }

        let node = makeNode()
        node.name = name
        addChild(node)
        return node
    }
}
#endif
