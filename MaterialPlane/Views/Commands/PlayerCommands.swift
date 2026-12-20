//
//  PlayerCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/18/26.
//

import SwiftUI

/// Commands in the Window menu that open the Player View.
struct PlayerCommands: Commands {
    /// Action that opens a window.
    /// Session of the focused scene.
    @Environment(\.openWindow) private var openWindow
    @FocusedValue(Session.self) private var session

    var body: some Commands {
        CommandGroup(after: .singleWindowList) {
            Button {
                guard let session else { return }
                openWindow(id: "player", value: session.id)
            } label: {
                Label("Player Window", systemImage: "macwindow")
            }
            .keyboardShortcut("p", modifiers: [.shift, .command])
            .disabled(session == nil)
        }
    }
}
