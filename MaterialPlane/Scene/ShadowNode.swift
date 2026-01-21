//
//  ShadowNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/20/26.
//

import SpriteKit

/// A node that renders a shadow with the shape of a texture.
class ShadowNode: SKCropNode {
    private let spriteNode: SKSpriteNode
    private let backgroundNode: SKSpriteNode

    /// Defines the point in the shadow that corresponds to the node’s position.
    var anchorPoint: CGPoint {
        get { spriteNode.anchorPoint }
        set {
            backgroundNode.anchorPoint = newValue
            spriteNode.anchorPoint = newValue
        }
    }

    /// The shadow color.
    var color: NSColor {
        get { backgroundNode.color }
        set { backgroundNode.color = newValue }
    }

    /// The dimensions of the shadow, in points.
    var size: CGSize {
        get { spriteNode.size }
        set {
            spriteNode.size = newValue
            backgroundNode.size = newValue
        }
    }

    init(texture: SKTexture, color: NSColor = .black.withAlphaComponent(0.5), size: CGSize) {
        spriteNode = SKSpriteNode(texture: texture, size: size)
        backgroundNode = SKSpriteNode(color: color, size: size)

        super.init()

        maskNode = spriteNode
        addChild(backgroundNode)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
