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
            NSImage(resource: .token)
        }
    }
}
