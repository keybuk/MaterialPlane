//
//  DungeonScene.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/16/25.
//

import AVFoundation
import SpriteKit
import UniformTypeIdentifiers

class DungeonScene: SKScene {
    let dungeon: Dungeon

    init(dungeon: Dungeon, size: CGSize = .zero) {
        self.dungeon = dungeon

        super.init(size: size)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func didMove(to view: SKView) {
        // Fill the view, and resize the scene to fill it.
        size = view.frame.size
        scaleMode = .resizeFill

        let cameraNode = SKCameraNode()
        addChild(cameraNode)
        camera = cameraNode

        updateNodes()
    }

    func updateNodes() {
        if childNode(withName: "map") == nil,
           let mapURL = dungeon.mapUrl,
           let fileType = UTType(filenameExtension: mapURL.pathExtension) {
            guard mapURL.startAccessingSecurityScopedResource() else {
                // FIXME: Don't crash here
                fatalError("Can't access the map")
            }

            if fileType.isSubtype(of: .image) {
                guard let data = try? Data(contentsOf: mapURL),
                      let image = NSImage(data: data) else {
                    // FIXME: Don't crash here
                    fatalError("Couldn't load image data")
                }

                let texture = SKTexture(image: image)
                let map = SKSpriteNode(texture: texture)
                map.name = "map"

                addChild(map)
            } else if fileType.isSubtype(of: .movie) {
                let playerItem = AVPlayerItem(url: mapURL)
                let player = AVQueuePlayer(playerItem: playerItem)
                let looper = AVPlayerLooper(player: player, templateItem: playerItem)

                let map = SKVideoNode(avPlayer: player)
                map.name = "map"
                map.userData = ["looper": looper]

                addChild(map)
                map.play()
            } else {
                // FIXME: Don't crash here
                fatalError("Unknown type of URL: \(fileType)")
            }

            mapURL.stopAccessingSecurityScopedResource()
        }
    }
}
