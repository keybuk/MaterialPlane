//
//  TokenNode.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/21/26.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import FifthEdition
import OrderedCollections
import OSLog
import SpriteKit

/// Node rendering a token.
final class TokenNode: SKNode {
    /// Key of the token in the dungeon.
    let key: Dungeon.Key

    /// Token rendered, or `nil` once it has been removed from the dungeon.
    var token: Token?

    /// Sprite node containing the token.
    let spriteNode: SKSpriteNode

    /// Sprite node containing the token outline.
    var outlineNode: SKSpriteNode?

    /// Color of outline node.
    var outlineColor = NSColor.clear {
        didSet {
            outlineNode?.color = outlineColor
        }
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

    /// Create a node for a token.
    /// - Parameters:
    ///   - key: Key of the token in the dungeon.
    ///   - url: URL of the token's image file, as found by its dungeon. The file must exist.
    ///   - size: Size of the token.
    init(forKey key: Dungeon.Key, url: URL?, size: CGSize) {
        self.key = key

        guard let url, let texture = SKTexture(contentsOf: url) else {
            preconditionFailure("Failed to load image data from token")
        }
        spriteNode = SKSpriteNode(texture: texture, size: size)
        spriteNode.name = "token"

        super.init()

        zPosition = DungeonScene.ZPosition.tokens.rawValue

        addChild(spriteNode)

        generateOutlineNode(size: size)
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

    /// Task generating outline node.
    private var outlineTask: Task<Void, Never>?

    /// Generate ``outlineNode`` in the background.
    /// - Parameter size: Size of texture to create.
    private func generateOutlineNode(size tokenSize: CGSize) {
        outlineTask?.cancel()
        outlineTask = Task {
            guard let tokenImage = spriteNode.texture?.cgImage(),
                  let (outlineImage, outlineSize) = await Self.generateOutline(
                      from: tokenImage,
                      size: tokenSize,
                      lineWidth: 2,
                  ),
                  !Task.isCancelled
            else { return }

            self.outlineNode?.removeFromParent()

            let outlineNode = SKSpriteNode(
                texture: SKTexture(cgImage: outlineImage),
                color: outlineColor,
                size: outlineSize,
            )
            outlineNode.name = "outline"
            outlineNode.colorBlendFactor = 1

            self.addChild(outlineNode)
            self.outlineNode = outlineNode
        }
    }

    /// Generate an outline of an image.
    /// - Parameters:
    ///   - cgImage: Source image.
    ///   - size: Intended renderded size.
    ///   - lineWidth: Width of the outline.
    /// - Returns: Outline image and its size, or `nil` on failure.
    ///
    /// The returned image will have a size at least as large as `cgImage`, extended by `lineWidth` points according to
    /// an intended rendered size of `size`.
    @concurrent
    private static func generateOutline(from cgImage: CGImage,
                                        size: CGSize,
                                        lineWidth: CGFloat)
        async -> (CGImage, CGSize)?
    {
        let inputImage = CIImage(cgImage: cgImage)
        let scaleFactor = CGSize(width: cgImage.width, height: cgImage.height) / size

        // Extract the alpha channel as a mask.
        let colorMatrix = CIFilter.colorMatrix()
        colorMatrix.rVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        colorMatrix.gVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        colorMatrix.bVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        colorMatrix.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        colorMatrix.biasVector = CIVector()
        colorMatrix.inputImage = inputImage

        // Dilate the alpha mask to stroke the image.
        let morphologyMaximum = CIFilter.morphologyMaximum()
        morphologyMaximum.radius = Float(lineWidth * scaleFactor.max)
        morphologyMaximum.inputImage = colorMatrix.outputImage

        // Subtract the original mask to get just the outline.
        let subtractBlendMode = CIFilter.subtractBlendMode()
        subtractBlendMode.backgroundImage = colorMatrix.outputImage
        subtractBlendMode.inputImage = morphologyMaximum.outputImage

        // Create a solid white image.
        let colorImage = CIImage(color: CIColor.white)
            .cropped(to: subtractBlendMode.outputImage?.extent ?? .zero)

        // Blend together with the outline mask to extract the outline alone.
        let blendWithMask = CIFilter.blendWithMask()
        blendWithMask.inputImage = colorImage
        blendWithMask.maskImage = subtractBlendMode.outputImage

        // Create an SKTexture.
        guard let outputImage = blendWithMask.outputImage,
              let outputCGImage = CIContext().createCGImage(outputImage,
                                                            from: outputImage.extent)
        else {
            Logger.scene.error("Failed to generate outline texture")
            return nil
        }

        let outputSize = CGSize(width: CGFloat(outputCGImage.width),
                                height: CGFloat(outputCGImage.height)) / scaleFactor

        return (outputCGImage, outputSize)
    }

    /// Update the token node.
    /// - Parameter token: Token to update from.
    /// - Returns: `true` if the node was updated.
    func update(from token: Token) -> Bool {
        guard token != self.token else { return false }
        Logger.scene.debug("🧌 \(token.creature?.name ?? token.asset?.name ?? self.key.uuidString)")

        var didChange = false

        if !size.isAlmostEqual(to: token.size) {
            size = token.size
            Logger.scene.debug("size ← \(String(describing: self.size), privacy: .public)")
            didChange = true
        }

        if !position.isAlmostEqual(to: token.position) {
            position = token.position
            Logger.scene.debug("position ← \(String(describing: self.position), privacy: .public)")
            didChange = true
        }

        if !zRotation.isAlmostEqual(to: token.rotation) {
            zRotation = token.rotation
            Logger.scene.debug("zRotation ← \(self.zRotation, privacy: .public)")
            didChange = true
        }

        self.token = token
        return didChange
    }

    override func calculateAccumulatedFrame() -> CGRect {
        // Don't include outlineNode in accumulated frame calculations.
        spriteNode
            .calculateAccumulatedFrame()
            .applying(transform)
    }
}
