//
//  ToolsCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/23/25.
//

import SwiftUI

struct ToolsCommands: Commands {
    @FocusedBinding(\.editingTool) private var editingTool

    var body: some Commands {
        CommandMenu("Tools") {
            Picker("Area of Effect", selection: $editingTool) {
                Label("Select", systemImage: "pointer.arrow")
                    .tag(EditingTool.select)
                    .help("Select Tokens")
                    .keyboardShortcut(" ", modifiers: [])

                Label("Hand", systemImage: "hand.raised.fill")
                    .tag(EditingTool.hand)
                    .help("Pan The Map")
                    .keyboardShortcut("V", modifiers: [])

                Label("Grid", systemImage: "grid")
                    .tag(EditingTool.grid)
                    .help("Scale Map to Grid")
                    .keyboardShortcut("G", modifiers: [])

                Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                    .tag(EditingTool.room)
                    .help("Create Rooms")
                    .keyboardShortcut("R", modifiers: [])

                Label("Measure", systemImage: "ruler.fill")
                    .tag(EditingTool.measure)
                    .help("Measure Distances")
                    .keyboardShortcut("M", modifiers: [])
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(editingTool == nil)
        }
    }
}
