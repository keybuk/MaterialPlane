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
            .keyboardShortcut("M")
            .disabled(editor?.isPlayerView ?? true)

            Divider()

            Picker("Area of Effect", selection: Binding {
                editor?.tool ?? .select
            } set: { tool in
                editor?.tool = tool
            }) {
                Label("Sphere", systemImage: "circle")
                    .tag(Editor.Tool.effect(.sphere))
                    .help("Add a Sphere area effect")
                    .keyboardShortcut("O", modifiers: [])

                Label("Emanation", systemImage: "smallcircle.filled.circle")
                    .tag(Editor.Tool.effect(.emanation))
                    .help("Add an Emanation area effect")
                    .keyboardShortcut("E", modifiers: [])

                Label("Cylinder", systemImage: "cylinder")
                    .tag(Editor.Tool.effect(.cylinder))
                    .help("Add a Cylinder area effect")
                    .keyboardShortcut("Y", modifiers: [])

                Label("Cube", systemImage: "cube")
                    .tag(Editor.Tool.effect(.cube))
                    .help("Add a Cube area effect")
                    .keyboardShortcut("U", modifiers: [])

                Label("Line", systemImage: "line.diagonal")
                    .tag(Editor.Tool.effect(.line))
                    .help("Add a Line area effect")
                    .keyboardShortcut("L", modifiers: [])

                Label("Line of Sight", systemImage: "eye")
                    .tag(Editor.Tool.effect(.lineOfSight))
                    .help("Add a Line of Sight area effect")
                    .keyboardShortcut("I", modifiers: [])

                Label("Cone", systemImage: "cone")
                    .tag(Editor.Tool.effect(.cone))
                    .help("Add a Cone area effect")
                    .keyboardShortcut("C", modifiers: [])
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(editor?.isPlayerView ?? true)
        }
    }
}
