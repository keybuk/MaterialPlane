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
    var skTexture: SKTexture? {
        guard contentType.isSubtype(of: .image) else { return nil }

        var image: NSImage?
        if let url {
            image = NSImage(contentsOf: url)
        } else if let fileData = fileWrapper?.regularFileContents {
            image = NSImage(data: fileData)
        } else if let data {
            image = NSImage(data: data)
        }
        guard let image else { return nil }

        return SKTexture(image: image)
    }

    var avAsset: AVAsset? {
        guard contentType.isSubtype(of: .video) else { return nil }

        if let url {
            return AVURLAsset(url: url)
        } else if let data = fileWrapper?.regularFileContents ?? data {
            let tempURL = URL.temporaryDirectory.appending(path: path, directoryHint: .notDirectory)
            guard let _ = try? data.write(to: tempURL) else { return nil }

            return AVURLAsset(url: tempURL)
        } else {
            return nil
        }
    }

    func makeNode(name: String) -> SKNode {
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
