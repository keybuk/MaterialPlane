//
//  NSEvent+Flags.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/28/26.
//

import AppKit

nonisolated extension NSEvent {
    var keyModifierFlags: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(
            rawValue: modifierFlags.rawValue
                & NSEvent.ModifierFlags.deviceIndependentFlagsMask.rawValue,
        )
    }
}
