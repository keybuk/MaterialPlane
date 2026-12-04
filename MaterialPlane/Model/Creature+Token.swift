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
    /// Returns the file at `tokenURL` if it exists, otherwse returns the default token resource image.
    var tokenImage: NSImage {
        if let tokenURL, let image = NSImage(contentsOf: tokenURL) {
            image
        } else {
            NSImage(named: "Token")!
        }
    }

    /// Asset for the creature's token image.
    ///
    /// Returns an asset that uses the file at `tokenURL` in place if it exists, otherwise returns the asset for the
    /// default token resource image.
    var tokenAsset: Asset {
        if let tokenURL, FileManager.default.fileExists(atPath: tokenURL.filePath) {
            Asset(url: tokenURL)
        } else {
            .defaultToken
        }
    }
}

extension Asset {
    /// Asset for the default token resource image, used in place from the app bundle.
    static var defaultToken: Asset {
        guard let url = Bundle.main.url(forResource: "Token", withExtension: "png") else {
            preconditionFailure("Failed to find Token resource")
        }

        return Asset(url: url)
    }
}
