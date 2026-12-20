//
//  Creature+Token.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/19/26.
//

import AppKit
import FifthEdition
import Foundation

extension Creature {
    /// Number of grid squares for this creature.
    ///
    /// Where the creature has multiple sizes, the largest is returned.
    var gridSquares: Int {
        size.sizes.max()?.gridSquares ?? 1
    }

    /// URL of token image for this creature.
    var tokenURL: URL? {
        if let tokenPath {
            URL.applicationSupportDirectory.appending(path: tokenPath)
        } else {
            nil
        }
    }

    /// Token image for this creature.
    ///
    /// Returns the file at `tokenURL` if it exists, otherwise returns the default token resource image.
    var tokenImage: NSImage {
        if let tokenURL, let image = NSImage(contentsOf: tokenURL) {
            return image
        }

        guard let image = NSImage(named: "Token") else {
            preconditionFailure("Failed to find Token resource")
        }

        return image
    }

    /// Asset for the creature's token image.
    ///
    /// Returns an asset that uses the file at `tokenURL` in place if it exists, otherwise returns the asset for the
    /// default token resource image.
    var tokenAsset: Asset {
        if let tokenURL, FileManager.default.fileExists(atPath: tokenURL.filePath) {
            .url(tokenURL)
        } else {
            .defaultToken
        }
    }
}
