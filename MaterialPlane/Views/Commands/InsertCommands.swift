//
//  InsertCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

struct InsertCommands: Commands {
    @FocusedBinding(\.editor) private var editor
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

            Button {
                editor?.tool = .effect
                editor?.effect = .sphere
            } label: {
                Label("Sphere", systemImage: "circle")
            }
            .keyboardShortcut("O", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Button {
                editor?.tool = .effect
                editor?.effect = .emanation
            } label: {
                Label("Emanation", systemImage: "smallcircle.filled.circle")
            }
            .keyboardShortcut("E", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Button {
                editor?.tool = .effect
                editor?.effect = .cylinder
            } label: {
                Label("Cylinder", systemImage: "cylinder")
            }
            .keyboardShortcut("Y", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Button {
                editor?.tool = .effect
                editor?.effect = .cube
            } label: {
                Label("Cube", systemImage: "cube")
            }
            .keyboardShortcut("U", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Button {
                editor?.tool = .effect
                editor?.effect = .line
            } label: {
                Label("Line", systemImage: "line.diagonal")
            }
            .keyboardShortcut("L", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Button {
                editor?.tool = .effect
                editor?.effect = .line
            } label: {
                Label("Line of Sight", systemImage: "eye")
            }
            .keyboardShortcut("I", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)

            Button {
                editor?.tool = .effect
                editor?.effect = .cone
            } label: {
                Label("Cone", systemImage: "cone")
            }
            .keyboardShortcut("C", modifiers: [])
            .disabled(editor?.role != .dungeonMaster)
            #endif
        }
    }
}
