//
//  NSPasteboard+Types.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import AppKit
import UniformTypeIdentifiers

nonisolated extension NSPasteboard.PasteboardType {
    static let creature = NSPasteboard.PasteboardType(UTType.creature.identifier)
    static let token = NSPasteboard.PasteboardType(UTType.token.identifier)
    static let tokenImage = NSPasteboard.PasteboardType(UTType.tokenImage.identifier)
}
