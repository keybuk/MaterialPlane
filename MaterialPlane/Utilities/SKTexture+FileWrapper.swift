//
//  SKTexture+FileWrapper.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/23/26.
//

import ImageIO
import SpriteKit

nonisolated extension SKTexture {
    /// Create a new texture object from a file wrapper.
    /// - Parameter fileWrapper: File wrapper containing the texture data.
    ///
    /// This use Image I/O so that the original pixel size is preserved, bypassing `NSImage` UI scaling.
    convenience init?(fileWrapper: FileWrapper) {
        guard let data = fileWrapper.regularFileContents,
              let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        else {
            return nil
        }

        self.init(cgImage: image)
    }
}
