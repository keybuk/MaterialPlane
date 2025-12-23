//
//  ScreenCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct ScreenCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    @FocusedValue(\.dungeon) private var dungeon: Dungeon?

    let screenManager: ScreenManager

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            ScreenMenu(screenManager: screenManager) {
                PlayerView(dungeon: dungeon!)
            }
            .disabled(dungeon == nil)

            Button {
                openWindow(id: "player", value: dungeon!.id)
            } label: {
                Text("Player Window")
            }
            .keyboardShortcut("n", modifiers: [.shift, .command])
            .disabled(dungeon == nil)
        }
    }
}
