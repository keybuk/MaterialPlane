//
//  MapNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import AVFoundation
import SpriteKit

class MapNode: SKNode {
    let key: Dungeon.Key

    var spriteNode: SKSpriteNode?
    var videoNode: SKVideoNode?

    init(forKey key: Dungeon.Key, map: Map) {
        self.key = key

        super.init()

        zPosition = DungeonScene.ZPosition.maps.rawValue

        if let texture = map.skTexture {
            let spriteNode = SKSpriteNode(texture: texture)

            addChild(spriteNode)
            self.spriteNode = spriteNode
//        } else if let asset = map.avAsset {
//            let playerItem = AVPlayerItem(asset: asset)
//            let player = AVQueuePlayer(playerItem: playerItem)
//            let looper = AVPlayerLooper(player: player,
//                                        templateItem: playerItem)
//
//            let videoNode = SKVideoNode(avPlayer: player)
//            videoNode.userData = [
//                "looper": looper,
//            ]
//            videoNode.play()
//
//            addChild(videoNode)
//            self.videoNode = videoNode
        } else {
            // FIXME: Don't crash here.
            fatalError("Map asset is neither an image or video")
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    /// Defines the point in the node's coordinate space that corresponds to the node’s position in its parent's.
    var anchorPoint: CGPoint {
        get {
            spriteNode?.anchorPoint ?? videoNode?.anchorPoint ?? .zero
        }
        set {
            spriteNode?.anchorPoint = newValue
            videoNode?.anchorPoint = newValue
        }
    }

    /// The bounds of the node in its own coordinate space.
    var bounds: CGRect {
        CGRect(bounds: spriteNode?.size ?? videoNode?.size ?? .zero,
               anchorPoint: anchorPoint)
    }
}
