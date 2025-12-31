//
//  ToolsCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/23/25.
//

import SwiftUI

struct ToolsCommands: Commands {
    @FocusedValue(\.editor) private var editor: Editor?

    var body: some Commands {
        CommandMenu("Tools") {
            Picker("Area of Effect", selection: Binding {
                editor?.tool ?? .select
            } set: { tool in
                editor?.tool = tool
            }) {
                Label("Select", systemImage: "pointer.arrow")
                    .tag(Editor.Tool.select)
                    .help("Select Tokens")
                    .keyboardShortcut(" ", modifiers: [])

                Label("Hand", systemImage: "hand.raised.fill")
                    .tag(Editor.Tool.hand)
                    .help("Pan The Map")
                    .keyboardShortcut("V", modifiers: [])
                
                Label("Grid", systemImage: "grid")
                    .tag(Editor.Tool.grid)
                    .help("Scale Map to Grid")
                    .keyboardShortcut("G", modifiers: [])
                
                Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                    .tag(Editor.Tool.room)
                    .help("Create Rooms")
                    .keyboardShortcut("R", modifiers: [])
                
                Label("Measure", systemImage: "ruler.fill")
                    .tag(Editor.Tool.measure)
                    .help("Measure Distances")
                    .keyboardShortcut("M", modifiers: [])
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(editor?.isPlayerView ?? true)
        }
    }
}
