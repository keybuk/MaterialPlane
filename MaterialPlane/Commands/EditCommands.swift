//
//  EditCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/4/26.
//

import OrderedCollections
import SwiftUI

struct EditCommands: Commands {
    // We send commands to DungeonSceneView via AppKit actions, since they generally use view and scene properties.
    // But SwiftUI won't refresh the disabled state unless we observe some property, so observe the dungeon's
    // selectedTokens property.

    @FocusedObject private var dungeon: Dungeon?

    var body: some Commands {
        // Ideally we'd clean up this menu: place Duplicate before Delete, add a ⌘⌫ keyboard shortcut for Delete,
        // and insert a divider between Delete and Select All; but then we lose the default implementations of
        // Cut, Copy, Paste, and Delete and cannot replicate them. Fuck yeah, SwiftUI!
        CommandGroup(after: .pasteboard) {
            Button {
                NSApp.sendAction(#selector(DungeonSceneView.deselectAll(_:)), to: nil, from: nil)
            } label: {
                Label("Deselect All", systemImage: "text.page.slash")
            }
            .keyboardShortcut("A", modifiers: [.option, .command])
            .disabled(
                dungeon?.selectedTokens != nil
                    && !canPerformAction(#selector(DungeonSceneView.deselectAll(_:))),
            )

            Button {
                NSApp.sendAction(#selector(DungeonSceneView.invertSelection(_:)), to: nil, from: nil)
            } label: {
                Label("Invert Selection", systemImage: "rectangle.trailinghalf.filled")
            }
            .keyboardShortcut("I", modifiers: [.shift, .command])
            .disabled(
                dungeon?.selectedTokens != nil
                    && !canPerformAction(#selector(DungeonSceneView.invertSelection(_:))),
            )

            Button {
                NSApp.sendAction(#selector(DungeonSceneView.duplicate(_:)), to: nil, from: nil)
            } label: {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }
            .keyboardShortcut("D")
            .disabled(
                dungeon?.selectedTokens != nil
                    && !canPerformAction(#selector(DungeonSceneView.duplicate(_:))),
            )
        }
    }

    private func canPerformAction(_ action: Selector) -> Bool {
        guard let target = NSApp.target(forAction: action, to: nil, from: nil) as? NSMenuItemValidation
        else { return false }

        let item = NSMenuItem()
        item.action = action
        return target.validateMenuItem(item)
    }
}
