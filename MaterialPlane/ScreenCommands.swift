//
//  ScreenCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct ScreenCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    @FocusedValue(\.dungeon) private var focusedDungeon: Dungeon?

    let screenManager: ScreenManager

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            ScreenMenu(screenManager: screenManager) {
                PlayerView(dungeon: focusedDungeon!)
            }
            .disabled(focusedDungeon == nil)

            Button {
                openWindow(id: "player", value: focusedDungeon!.id)
            } label: {
                Text("Player Window")
            }
            .keyboardShortcut("n", modifiers: [.shift, .command])
            .disabled(focusedDungeon == nil)
        }
    }
}
