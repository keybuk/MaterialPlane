//
//  SKNode+Scene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/10/26.
//

import SpriteKit

extension SKNode {
    /// Returns the map this node represents, or `nil` if not a map node.
    var map: Map? {
        get { userData?["map"] as? Map }
        set {
            if userData == nil { userData = [:] }
            userData!["map"] = newValue
        }
    }

    /// Returns the token this node represents, or `nil` if not a token node.
    var token: Token? {
        get { userData?["token"] as? Token }
        set {
            if userData == nil { userData = [:] }
            userData!["token"] = newValue
        }
    }
}
