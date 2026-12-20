//
//  PlayerCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/18/26.
//

import SwiftUI

struct PlayerCommands: Commands {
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
