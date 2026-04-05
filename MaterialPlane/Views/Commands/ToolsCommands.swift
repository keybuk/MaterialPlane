//
//  ToolsCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/23/25.
//

import SwiftUI

struct ToolsCommands: Commands {
    @FocusedBinding(\.editor) private var editor

    var body: some Commands {
        CommandMenu("Tools") {
            Toggle(isOn: binding(tool: .select)) {
                Label("Select", systemImage: "pointer.arrow")
            }
            .keyboardShortcut(" ", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Toggle(isOn: binding(tool: .hand)) {
                Label("Hand", systemImage: "hand.raised.fill")
            }
            .keyboardShortcut("V", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            #if DEBUG
            Toggle(isOn: binding(tool: .effect)) {
                Label("Effect", systemImage: "circle.badge.plus")
            }
            .keyboardShortcut("F", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Toggle(isOn: binding(tool: .measure)) {
                Label("Measure", systemImage: "ruler.fill")
            }
            .keyboardShortcut("M", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)
            #endif

            Toggle(isOn: binding(tool: .grid)) {
                Label("Grid", systemImage: "grid")
            }
            .keyboardShortcut("G", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            #if DEBUG
            Toggle(isOn: binding(tool: .room)) {
                Label("Room", systemImage: "square.split.bottomrightquarter.fill")
            }
            .keyboardShortcut("R", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)
            #endif
        }
    }

    private func binding(tool: Editor.Tool) -> Binding<Bool> {
        Binding {
            editor?.tool == tool
        } set: { newValue in
            if newValue {
                editor?.tool = tool
            }
        }
    }
}
