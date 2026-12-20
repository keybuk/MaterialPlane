//
//  NSPasteboard+Types.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import AppKit
import UniformTypeIdentifiers

extension NSPasteboard.PasteboardType {
    /// Pasteboard type of a 5etools creature.
    static let creature = NSPasteboard.PasteboardType(UTType.creature.identifier)

    /// Pasteboard type of a Material Plane token.
    static let token = NSPasteboard.PasteboardType(UTType.token.identifier)

    /// Pasteboard type of a Material Plane token image.
    static let tokenImage = NSPasteboard.PasteboardType(UTType.tokenImage.identifier)
}
