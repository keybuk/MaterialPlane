//
//  ScreenCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct ScreenCommands: Commands {
    @FocusedObject private var dungeon: Dungeon?
    @FocusedValue(Session.self) private var session

    var body: some Commands {
        CommandGroup(after: .singleWindowList) {
            let screens = Screens.shared

            ForEach(screens.available, id: \.self) { screen in
                Toggle(isOn: Binding(get: { screens.isOpen(screen) },
                                     set: { isActive in
                                         if isActive {
                                             screens.openScreen(screen) {
                                                 if let session, let dungeon {
                                                     PlayerView(session: session, dungeon: dungeon)
                                                 } else {
                                                     Spacer()
                                                 }
                                             }
                                         } else {
                                             screens.closeScreen(screen)
                                         }
                                     })) {
                    Label("Player Screen on \(screen.localizedName)", systemImage: "dot.scope.display")
                }
            }
        }
    }
}
