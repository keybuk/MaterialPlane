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
        size.sorted().reversed().first?.gridSquares ?? 1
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
    /// Returns the file at `tokenURL` if it exists, otherwse returns the default token resource image.
    var tokenImage: NSImage {
        if let tokenURL, let image = NSImage(contentsOf: tokenURL) {
            image
        } else {
            NSImage(named: "Token")!
        }
    }

    /// File wrapper for the creature's token image.
    ///
    /// Returns a wrapper for the filesystem file as `tokenURL` if it exists, otherwise returns a file wrapper
    /// representation of the default token resource image.
    var tokenFileWrapper: FileWrapper {
        if let tokenURL {
            do {
                return try FileWrapper(url: tokenURL)
            } catch {
                print("Failed to use token at \(tokenURL): \(error.localizedDescription)")
            }
        }

        guard let imageData = NSImage(resource: .token).pngRepresentation else {
            preconditionFailure("Failed to create PNG representation of Token resource")
        }

        let fileWrapper = FileWrapper(regularFileWithContents: imageData)
        fileWrapper.preferredFilename = "\(tokenName).png"
        return fileWrapper
    }
}

extension Size {
    /// Number of 5 ft grid squares occupied by creatures of this size.
    var gridSquares: Int {
        switch self {
        case .diminutive, .fine, .medium, .small, .tiny: 1
        case .large: 2
        case .huge: 3
        case .gargantuan: 4
        case .colossal: 4
        case .varies: 1
        }
    }
}
