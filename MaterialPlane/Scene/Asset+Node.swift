//
//  Asset+Node.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import AVFoundation
import SpriteKit
import UniformTypeIdentifiers

extension Asset {
    mutating func makeNode(name: String) -> SKNode {
        let node: SKNode
        if let texture = skTexture {
            node = SKSpriteNode(texture: texture)
        } else if let asset = avAsset {
            let playerItem = AVPlayerItem(asset: asset)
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

        node.name = name
        node.assetId = id
        return node
    }
}
