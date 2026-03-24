//
//  HelpCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/23/26.
//

import SwiftUI

struct HelpCommands: Commands {
    @Environment(\.openURL) private var openURL

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("Report a Problem...") {
                openURL(URL(string: "https://github.com/keybuk/MaterialPlane/issues/new")!)
            }
        }
    }
}
