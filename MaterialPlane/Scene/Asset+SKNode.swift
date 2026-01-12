//
//  Asset+SKNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import AVFoundation
import FifthEdition
import SpriteKit
import UniformTypeIdentifiers

extension Asset {
    var nodeName: String {
        id.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
    }

    func makeNode() -> AssetNode {
        let node: AssetNode
        if contentType.isSubtype(of: .image) {
            // TODO: use fileWrapper if available
            let image = NSImage(data: data!)!
            let texture = SKTexture(image: image)

            node = SKSpriteNode(texture: texture)
        } else if contentType.isSubtype(of: .movie) {
            // TODO: use fileWrapper if available
            let tempURL = URL.temporaryDirectory
                .appending(path: id.uuidString + "." + contentType.preferredFilenameExtension!)
            print("\(tempURL)")
            try! data!.write(to: tempURL)

            let playerItem = AVPlayerItem(url: tempURL)
            let player = AVQueuePlayer(playerItem: playerItem)
            let looper = AVPlayerLooper(player: player,
                                        templateItem: playerItem)

            let videoNode = SKVideoNode(avPlayer: player)
            videoNode.userData = [
                "looper": looper,
            ]
            videoNode.play()

            node = videoNode
        } else {
            fatalError("Bad asset type")
        }

        node.name = nodeName
        node.assetId = id

        return node
    }
}

extension AssetNode {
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
        get { userData?["tokenId"] as? Map.ID }
        set {
            if userData == nil { userData = [:] }
            userData!["tokenId"] = newValue
        }
    }
}
