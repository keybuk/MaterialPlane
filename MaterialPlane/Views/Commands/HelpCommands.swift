//
//  HelpCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/23/26.
//

import SwiftUI

/// Commands in the Help menu.
struct HelpCommands: Commands {
    /// Action that opens a URL.
    @Environment(\.openURL) private var openURL

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("Report a Problem...") {
                openURL(URL(string: "https://github.com/keybuk/MaterialPlane/issues/new")!)
            }
        }
    }
}
