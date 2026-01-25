//
//  TokenNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/21/26.
//

import FifthEdition
import SpriteKit

class TokenNode: SKNode, BoundableNode {
    var tokenId: Map.ID

    let spriteNode: SKSpriteNode

    init(for token: Token) {
        tokenId = token.id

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
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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
