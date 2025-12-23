//
//  InsertCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct InsertCommands: Commands {
    @FocusedValue(\.editor) private var editor: Editor?

    var body: some Commands {
        CommandMenu("Insert") {
            Button {
                editor?.showMapImporter = true
            } label: {
                Label("Map...", systemImage: "map")
            }
            .help("Insert a map into the dungeon")
        }
    }
}
