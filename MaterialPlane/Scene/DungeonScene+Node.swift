//
//  DungeonScene+Node.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import AVFoundation
import FifthEdition
import SpriteKit
import UniformTypeIdentifiers

extension DungeonScene {
    func updateMap(_ map: Map) -> SKNode {
        let name = map.id.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
        print("🗺️ \(name)")

        let node: AssetNode
        if let childNode = childNode(withName: name) as? AssetNode {
            node = childNode
        } else {
            print("name = \(map.name)")

            if map.contentType.isSubtype(of: .image) {
                // TODO: use the autosave cache URL rather than holding data
                let image = NSImage(data: map.data)!
                let texture = SKTexture(image: image)

                node = SKSpriteNode(texture: texture)
            } else if map.contentType.isSubtype(of: .movie) {
                // TODO: use the autosave cache when we have it
                let tempURL = URL.temporaryDirectory
                    .appending(path: map.id.uuidString + "." + map.contentType.preferredFilenameExtension!)
                print("\(tempURL)")
                try! map.data.write(to: tempURL)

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

            node.name = name
            node.zPosition = zPositionOfMaps

            if node.userData == nil {
                node.userData = [:]
            }
            node.userData!["map"] = map

            addChild(node)
            addGrid(for: node)
        }

        if node.position != map.position {
            node.position = map.position
            print("scale ← \(node.scale)")
        }

        if node.scale != map.scale {
            node.scale = map.scale
            print("scale ← \(node.scale)")
        }

        if node.anchorPoint != map.anchorPoint {
            node.anchorPoint = map.anchorPoint
            print("anchorPoint ← \(node.anchorPoint)")
        }

        return node
    }

    func updateToken(_ token: Token) -> SKNode {
        let name = token.id.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
        print("🧌 \(name)")

        let node: SKNode
        if let childNode = childNode(withName: name) {
            node = childNode
        } else {
            print("name = \(token.name)")
            print("creature = \(token.creature.name!)")

            guard token.contentType.isSubtype(of: .image) else {
                fatalError("Not an image")
            }

            // TODO: use the autosave cache URL rather than holding data
            let image = NSImage(data: token.data)!
            let texture = SKTexture(image: image)

            let spriteNode = SKSpriteNode(texture: texture)
            spriteNode.anchorPoint = .zero
            // FIXME: size probably belongs with the token
            spriteNode.size = gridSize * CGFloat(token.creature.gridSquares)

            node = spriteNode
            node.name = name

            node.position = token.position
            node.zPosition = zPositionOfTokens

            node.userData = [
                "token": token,
            ]

            addChild(node)
        }

        return node
    }
}
