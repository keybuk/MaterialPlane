//
//  ScreenCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct ScreenCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    @FocusedBinding(\.showPlayerScreen) private var showPlayerScreen
    @FocusedObject private var dungeon: Dungeon?

    let screenManager: ScreenManager

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            ScreenMenu(screenManager: screenManager) {
                if let dungeon {
                    PlayerView(dungeon: dungeon)
                } else {
                    Spacer()
                }
            }
            .disabled(dungeon == nil)

            Toggle(isOn: Binding($showPlayerScreen) ?? .constant(false)) {
                Label("Show Player Screen", systemImage: "eye.square")
            }
            .disabled(screenManager.activeScreens.isEmpty)
        }

        #if false
            CommandGroup(after: .singleWindowList) {
                Button {
                    // FIXME: Should be a better way than using the Dungeon reference.
                    openWindow(id: "player", value: dungeon!)
                } label: {
                    Text("Player Window")
                }
                .keyboardShortcut("n", modifiers: [.shift, .command])
                .disabled(dungeon == nil)
            }
        #endif
    }
}
