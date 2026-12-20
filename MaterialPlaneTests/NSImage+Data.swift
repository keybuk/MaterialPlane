//
//  NSImage+Data.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/20/26.
//

import AppKit

extension NSImage {
    /// A PNG representation of the bitmap image data.
    var pngRepresentation: Data? {
        if let tiffRepresentation, let bitmapImageRep = NSBitmapImageRep(data: tiffRepresentation) {
            bitmapImageRep.representation(using: .png, properties: [:])
        } else {
            nil
        }
    }
}
