//
//  PasteboardCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/4/26.
//

import OrderedCollections
import SwiftUI

struct PasteboardCommands: Commands {
    @FocusedObject private var dungeon: Dungeon?
    @FocusedValue(\.role) private var role

    var body: some Commands {
        // 💬 FB22181365: Ideally we'd clean up this menu: place Duplicate before Delete, add a ⌘⌫ keyboard shortcut
        // for Delete, and insert a divider between Delete and Select All; but then we lose the default implementations
        // of Cut, Copy, Paste, and Delete and cannot replicate them. Fuck yeah, SwiftUI!
        CommandGroup(after: .pasteboard) {
            Button {
                guard let dungeon, role == .dungeonMaster else { return }
                print("📋 Deselect All")
                dungeon.selectTokens([])
            } label: {
                Label("Deselect All", systemImage: "text.page.slash")
            }
            .keyboardShortcut("A", modifiers: [.option, .command])
            .disabled(
                role != .dungeonMaster
                    || dungeon?.selectedTokens.isEmpty ?? true,
            )

            Button {
                guard let dungeon, role == .dungeonMaster else { return }
                print("📋 Invert Selection")
                dungeon.selectTokens(
                    Set(dungeon.tokens.keys)
                        .subtracting(dungeon.selectedTokens),
                )
            } label: {
                Label("Invert Selection", systemImage: "rectangle.trailinghalf.filled")
            }
            .keyboardShortcut("I", modifiers: [.shift, .command])
            .disabled(
                role != .dungeonMaster
                    || dungeon?.tokens.isEmpty ?? true,
            )

            Button {
                guard let dungeon, let role, role == .dungeonMaster else { return }
                print("📋 Duplicate")
                let tokens = dungeon.selectedTokens.compactMap {
                    dungeon.tokens[$0]
                }

                _ = try? dungeon.addTokens(tokens, within: dungeon.camera[role]?.frame, actionName: "Duplicate")
            } label: {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }
            .keyboardShortcut("D")
            .disabled(
                role != .dungeonMaster
                    || dungeon?.selectedTokens.isEmpty ?? true,
            )
        }
    }
}
