//
//  InsertCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct InsertCommands: Commands {
    @FocusedBinding(\.selectedTool) private var selectedTool
    @FocusedBinding(\.showMapImporter) private var showMapImporter

    var body: some Commands {
        CommandMenu("Insert") {
            Button {
                showMapImporter = true
            } label: {
                Label("Map...", systemImage: "map")
            }
            .help("Insert a map into the dungeon")
            .keyboardShortcut("M")
            .disabled(showMapImporter == nil)

            Divider()

            Picker("Area of Effect", selection: $selectedTool) {
                Label("Sphere", systemImage: "circle")
                    .tag(Tool.effect(.sphere))
                    .help("Add a Sphere area effect")
                    .keyboardShortcut("O", modifiers: [])

                Label("Emanation", systemImage: "smallcircle.filled.circle")
                    .tag(Tool.effect(.emanation))
                    .help("Add an Emanation area effect")
                    .keyboardShortcut("E", modifiers: [])

                Label("Cylinder", systemImage: "cylinder")
                    .tag(Tool.effect(.cylinder))
                    .help("Add a Cylinder area effect")
                    .keyboardShortcut("Y", modifiers: [])

                Label("Cube", systemImage: "cube")
                    .tag(Tool.effect(.cube))
                    .help("Add a Cube area effect")
                    .keyboardShortcut("U", modifiers: [])

                Label("Line", systemImage: "line.diagonal")
                    .tag(Tool.effect(.line))
                    .help("Add a Line area effect")
                    .keyboardShortcut("L", modifiers: [])

                Label("Line of Sight", systemImage: "eye")
                    .tag(Tool.effect(.lineOfSight))
                    .help("Add a Line of Sight area effect")
                    .keyboardShortcut("I", modifiers: [])

                Label("Cone", systemImage: "cone")
                    .tag(Tool.effect(.cone))
                    .help("Add a Cone area effect")
                    .keyboardShortcut("C", modifiers: [])
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(selectedTool == nil)
        }
    }
}
