//
//  NSEvent+Flags.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/28/26.
//

import AppKit

extension NSEvent {
    /// Modifier keys held during the event, without the device-dependent flags.
    var keyModifierFlags: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(
            rawValue: modifierFlags.rawValue
                & NSEvent.ModifierFlags.deviceIndependentFlagsMask.rawValue,
        )
    }
}
