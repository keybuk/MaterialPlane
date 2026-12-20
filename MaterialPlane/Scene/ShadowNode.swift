//
//  ShadowNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/20/26.
//

import SpriteKit

/// A node that renders a shadow with the shape of a texture.
final class ShadowNode: SKCropNode {
    /// Sprite node containing the token, used as a mask.
    let spriteNode: SKSpriteNode

    /// Sprite node containing the background.
    let backgroundNode: SKSpriteNode

    /// The shadow color.
    var color: NSColor {
        get { backgroundNode.color }
        set { backgroundNode.color = newValue }
    }

    /// Create a shadow node.
    /// - Parameters:
    ///   - texture: Texture whose shape the shadow takes.
    ///   - color: Color of the shadow.
    ///   - size: Size of the shadow.
    init(texture: SKTexture, color: NSColor = .black.withAlphaComponent(0.5), size: CGSize) {
        spriteNode = SKSpriteNode(texture: texture, size: size)
        backgroundNode = SKSpriteNode(color: color, size: size)
        backgroundNode.name = "background"

        super.init()

        zPosition = DungeonScene.ZPosition.tokens.rawValue

        maskNode = spriteNode
        addChild(backgroundNode)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override var xScale: CGFloat {
        get { 1 }
        set { preconditionFailure("xScale is not writable") }
    }

    override var yScale: CGFloat {
        get { 1 }
        set { preconditionFailure("yScale is not writable") }
    }

    override var description: String {
        "<\(String(reflecting: type(of: self)))>"
            + super.description.trimmingPrefix("<SKCropNode>")
    }

    /// The dimensions of the shadow, in points.
    var size: CGSize {
        get { spriteNode.size }
        set {
            spriteNode.size = newValue
            backgroundNode.size = newValue
        }
    }
}
