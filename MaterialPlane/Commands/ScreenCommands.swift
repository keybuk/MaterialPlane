//
//  ScreenCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct ScreenCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    @FocusedBinding(\.dungeon) private var dungeon: Dungeon?
    @FocusedValue(\.editor) private var editor: Editor?

    let screenManager: ScreenManager

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            ScreenMenu(screenManager: screenManager) {
                PlayerView(dungeon: Binding($dungeon)!)
            }
            .disabled(dungeon == nil)

            Toggle(isOn: Binding {
                editor?.showPlayerScreen ?? false
            } set: { isActive in
                editor?.showPlayerScreen = isActive
            }) {
                Label("Show Player Screen", systemImage: "eye.square")
            }
            .disabled(screenManager.activeScreens.isEmpty)
        }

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
    }
}
