//
//  NSImage+Data.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/20/26.
//

import AppKit

extension NSImage {
    /// A PNG representation of the bitmap image data.
    var pngRepresentation: Data? {
        tiffRepresentation
            .flatMap { NSBitmapImageRep(data: $0) }?
            .representation(using: .png, properties: [:])
    }
}
