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

    /// Sprite node containing the token.
    let spriteNode: SKSpriteNode

    /// Sprite node containing the token outline.
    var outlineNode: SKSpriteNode?

    /// Task generating outline node.
    var outlineTask: Task<Void, Never>?

    /// Whether the node has been updated.
    private var wasUpdated: Bool = false

    init(forKey key: Dungeon.Key, token: Token) {
        self.key = key

        guard let texture = SKTexture(fileWrapper: token.fileWrapper) else {
            preconditionFailure("Failed to load image data from token")
        }
        spriteNode = SKSpriteNode(texture: texture, size: token.size)

        super.init()

        zPosition = DungeonScene.ZPosition.tokens.rawValue

        addChild(spriteNode)

        generateOutlineNode(size: token.size)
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

    /// Generate ``outlineNode`` in the background.
    /// - Parameter size: Size of texture to create.
    private func generateOutlineNode(size: CGSize) {
        let texture = spriteNode.texture
        outlineTask?.cancel()
        outlineTask = Task.detached {
            if let (texture, size) = await texture?.generateOutlineTexture(size: size, lineWidth: 2) {
                await MainActor.run {
                    guard !Task.isCancelled else { return }
                    self.outlineNode?.removeFromParent()

                    self.outlineNode = SKSpriteNode(texture: texture, color: .clear, size: size)
                    self.outlineNode!.colorBlendFactor = 1

                    self.addChild(self.outlineNode!)
                }
            }
        }
    }

    /// Update the token node.
    /// - Parameter token: Token to update from.
    /// - Returns: `true` if the node was updated.
    func update(from token: Token) -> Bool {
        guard let scene = scene as? DungeonScene else {
            preconditionFailure("update(from:) called while TokenNode not in scene")
        }
        print("🧌 \(token.creature?.name ?? token.fileWrapper.preferredFilename ?? key.uuidString)")

        var contentDidChange = !wasUpdated
        #if DEBUG
        if contentDidChange {
            scene.camera?.debugNode("Project\(name ?? "")", node: ProjectionNode(projecting: self, color: .brown))
        }
        #endif

        if !size.isAlmostEqual(to: token.size) {
            size = token.size
            print("size ← \(size)")
            contentDidChange = true
        }

        if !position.isAlmostEqual(to: token.position) {
            position = token.position
            print("position ← \(position)")
            contentDidChange = true
        }

        if !zRotation.isAlmostEqual(to: token.rotation) {
            zRotation = token.rotation
            print("zRotation ← \(zRotation)")
            contentDidChange = true
        }

        wasUpdated = true
        return contentDidChange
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
        CGRect(bounds: size)
    }

    /// The dimensions of the node in its parent's coordinate space.
    var size: CGSize {
        get { spriteNode.size.isFinite ? spriteNode.size : .zero }
        set {
            spriteNode.size = newValue
            generateOutlineNode(size: newValue)
        }
    }
}
