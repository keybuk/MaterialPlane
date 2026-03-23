//
//  SKTexture+Outline.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import SpriteKit

extension SKTexture {
    func generateOutlineTexture(size: CGSize, lineWidth: CGFloat) async -> (SKTexture, CGSize)? {
        let inputImage = CIImage(cgImage: cgImage())
        let scaleFactor = (self.size() / size).max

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
        morphologyMaximum.radius = Float(lineWidth * scaleFactor)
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
            print("Failed to generate outline texture")
            return nil
        }

        let texture = SKTexture(cgImage: outputCGImage)
        let size = size * texture.size() / self.size()

        return (texture, size)
    }
}
