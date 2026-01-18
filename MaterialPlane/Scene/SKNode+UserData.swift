//
//  SKNode+UserData.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import SpriteKit

extension SKNode {
    var assetId: Asset.ID? {
        get { userData?["assetId"] as? Asset.ID }
        set {
            if userData == nil { userData = [:] }
            userData!["assetId"] = newValue
        }
    }

    var mapId: Map.ID? {
        get { userData?["mapId"] as? Map.ID }
        set {
            if userData == nil { userData = [:] }
            userData!["mapId"] = newValue
        }
    }

    var tokenId: Token.ID? {
        get { userData?["tokenId"] as? Token.ID }
        set {
            if userData == nil { userData = [:] }
            userData!["tokenId"] = newValue
        }
    }
}
