//
//  TokenNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/21/26.
//

import FifthEdition
import SpriteKit

class TokenNode: SKNode {
    var key: Dungeon.Key

    let spriteNode: SKSpriteNode
    var outlineNode: SKSpriteNode?

    init(forKey key: Dungeon.Key, token: Token) {
        self.key = key

        guard let texture = token.skTexture else {
            // FIXME: Don't crash here.
            fatalError("Token has no texture")
        }

        let spriteNode = SKSpriteNode(texture: texture, size: token.size)
        spriteNode.anchorPoint = .center
        spriteNode.position = spriteNode.frame.center

        self.spriteNode = spriteNode

        super.init()

        zPosition = DungeonScene.ZPosition.tokens.rawValue

        addChild(spriteNode)

        Task.detached {
            if let (texture, size) = await texture.generateOutlineTexture(size: token.size, lineWidth: 2) {
                await MainActor.run { [weak self] in
                    let outlineNode = SKSpriteNode(texture: texture, color: .clear, size: size)
                    outlineNode.colorBlendFactor = 1

                    // Position the outlineNode's center point exactly over the spriteNode's so they line up.
                    outlineNode.anchorPoint = .center
                    outlineNode.position = spriteNode.position

                    self?.addChild(outlineNode)
                    self?.outlineNode = outlineNode
                }
            }
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func calculateAccumulatedFrame() -> CGRect {
        // Don't include outlineNode in accumulated frame calculations.
        spriteNode
            .calculateAccumulatedFrame()
            .applying(transform)
    }

    /// The bounds of the node in its own coordinate space.
    ///
    /// Returns the scale-adjusted bounds of the sprite node.
    var bounds: CGRect {
        CGRect(bounds: spriteNode.size, anchorPoint: spriteNode.anchorPoint)
    }

    /// The dimensions of the node in its parent's coordinate space.
    ///
    /// Returns the scale-adjusted size of the sprite node.
    var size: CGSize {
        get { spriteNode.size * scale }
        set { spriteNode.size = newValue / scale }
    }
}
