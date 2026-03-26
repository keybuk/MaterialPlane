//
//  InsertCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct InsertCommands: Commands {
    @FocusedBinding(\.selectedTool) private var selectedTool
    @FocusedBinding(\.showMapFileImporter) private var showMapFileImporter
    @FocusedBinding(\.showTokenFileImporter) private var showTokenFileImporter

    var body: some Commands {
        CommandMenu("Insert") {
            Button {
                showMapFileImporter = true
            } label: {
                Label("Map...", systemImage: "map")
            }
            .keyboardShortcut("M")
            .disabled(showMapFileImporter == nil)

            Button {
                showTokenFileImporter = true
            } label: {
                Label("Token...", systemImage: "map")
            }
            .keyboardShortcut("I")
            .disabled(showTokenFileImporter == nil)

            #if DEBUG
            Divider()

            Picker("Area of Effect", selection: $selectedTool) {
                Label("Sphere", systemImage: "circle")
                    .tag(Tool.effect(.sphere))
                    .keyboardShortcut("O", modifiers: [])

                Label("Emanation", systemImage: "smallcircle.filled.circle")
                    .tag(Tool.effect(.emanation))
                    .keyboardShortcut("E", modifiers: [])

                Label("Cylinder", systemImage: "cylinder")
                    .tag(Tool.effect(.cylinder))
                    .keyboardShortcut("Y", modifiers: [])

                Label("Cube", systemImage: "cube")
                    .tag(Tool.effect(.cube))
                    .keyboardShortcut("U", modifiers: [])

                Label("Line", systemImage: "line.diagonal")
                    .tag(Tool.effect(.line))
                    .keyboardShortcut("L", modifiers: [])

                Label("Line of Sight", systemImage: "eye")
                    .tag(Tool.effect(.lineOfSight))
                    .keyboardShortcut("I", modifiers: [])

                Label("Cone", systemImage: "cone")
                    .tag(Tool.effect(.cone))
                    .keyboardShortcut("C", modifiers: [])
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(selectedTool == nil)
            #endif
        }
    }
}
