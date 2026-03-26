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
                    .keyboardShortcut(" ", modifiers: [])

                Label("Hand", systemImage: "hand.raised.fill")
                    .tag(Tool.hand)
                    .keyboardShortcut("V", modifiers: [])

                Label("Grid", systemImage: "grid")
                    .tag(Tool.grid)
                    .keyboardShortcut("G", modifiers: [])

                #if DEBUG
                Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                    .tag(Tool.room)
                    .keyboardShortcut("R", modifiers: [])

                Label("Measure", systemImage: "ruler.fill")
                    .tag(Tool.measure)
                    .keyboardShortcut("M", modifiers: [])
                #endif
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(selectedTool == nil)
        }
    }
}
