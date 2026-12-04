//
//  SKTexture+URL.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/23/26.
//

import ImageIO
import SpriteKit

extension SKTexture {
    /// Create a new texture object from an image file.
    /// - Parameter url: URL of the image file.
    ///
    /// This uses Image I/O so that the file is read directly, and the original pixel size is preserved, bypassing
    /// `NSImage` UI scaling.
    convenience init?(contentsOf url: URL) {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        else {
            return nil
        }

        self.init(cgImage: image)
    }
}
