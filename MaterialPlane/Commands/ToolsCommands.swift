//
//  ToolsCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/23/25.
//

import SwiftUI

struct ToolsCommands: Commands {
    @FocusedBinding(\.selectedTool) private var selectedTool

    var body: some Commands {
        CommandMenu("Tools") {
            Picker("Area of Effect", selection: $selectedTool) {
                Label("Select", systemImage: "pointer.arrow")
                    .tag(Tool.select)
                    .help("Select Tokens")
                    .keyboardShortcut(" ", modifiers: [])

                Label("Hand", systemImage: "hand.raised.fill")
                    .tag(Tool.hand)
                    .help("Pan The Map")
                    .keyboardShortcut("V", modifiers: [])

                Label("Grid", systemImage: "grid")
                    .tag(Tool.grid)
                    .help("Scale Map to Grid")
                    .keyboardShortcut("G", modifiers: [])

                Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                    .tag(Tool.room)
                    .help("Create Rooms")
                    .keyboardShortcut("R", modifiers: [])

                Label("Measure", systemImage: "ruler.fill")
                    .tag(Tool.measure)
                    .help("Measure Distances")
                    .keyboardShortcut("M", modifiers: [])
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(selectedTool == nil)
        }
    }
}
