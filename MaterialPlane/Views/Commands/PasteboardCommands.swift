//
//  PasteboardCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/4/26.
//

import OrderedCollections
import OSLog
import SwiftUI

/// Commands in the Edit menu that act on the selection.
struct PasteboardCommands: Commands {
    /// Camera of the focused Dungeon Master view.
    /// Editor settings of the focused scene.
    /// Dungeon of the focused scene.
    @FocusedBinding(\.dungeonMasterCamera) private var dungeonMasterCamera
    @FocusedBinding(\.editor) private var editor
    @FocusedValue(Dungeon.self) private var dungeon

    var body: some Commands {
        // 💬 FB22181365: Ideally we'd clean up this menu: place Duplicate before Delete, add a ⌘⌫ keyboard shortcut
        // for Delete, and insert a divider between Delete and Select All; but then we lose the default implementations
        // of Cut, Copy, Paste, and Delete and cannot replicate them. Fuck yeah, SwiftUI!
        CommandGroup(after: .pasteboard) {
            Button {
                guard let dungeon, editor != nil else { return }
                Logger.views.debug("📋 Deselect All")
                dungeon.select([])
            } label: {
                Label("Deselect All", systemImage: "text.page.slash")
            }
            .keyboardShortcut("A", modifiers: [.option, .command])
            .disabled(
                editor == nil
                    || dungeon?.selection.isEmpty ?? true,
            )

            Button {
                guard let dungeon, editor != nil else { return }
                Logger.views.debug("📋 Invert Selection")
                dungeon.select(
                    dungeon.tokens.keys
                        .subtracting(dungeon.selection),
                )
            } label: {
                Label("Invert Selection", systemImage: "rectangle.trailinghalf.filled")
            }
            .keyboardShortcut("I", modifiers: [.shift, .command])
            .disabled(
                editor == nil
                    || dungeon?.tokens.isEmpty ?? true,
            )

            Button {
                guard let dungeon, editor != nil else { return }
                Logger.views.debug("📋 Duplicate")
                let tokens = dungeon.selection.compactMap { key in
                    dungeon.tokens[key]
                }

                dungeon.addTokens(
                    tokens,
                    within: dungeonMasterCamera?.frame,
                    actionName: String(
                        localized: "Duplicate",
                        comment: "Edit menu item, and its undo action name, for duplicating the selected tokens.",
                    ),
                )
            } label: {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }
            .keyboardShortcut("D")
            .disabled(
                editor == nil
                    || dungeon?.selection.isEmpty ?? true,
            )
        }
    }
}
