//
//  Token+Asset.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import SpriteKit

nonisolated extension Token {
    var skTexture: SKTexture? {
        guard let fileWrapper,
              let fileData = fileWrapper.regularFileContents,
              let image = NSImage(data: fileData)
        else { return nil }

        return SKTexture(image: image)
    }
}
