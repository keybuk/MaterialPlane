//
//  InsertCommands.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

/// Commands in the Insert menu that add maps, tokens and effects.
struct InsertCommands: Commands {
    /// Editor settings of the focused scene.
    /// Whether the focused scene shows its map file importer.
    /// Whether the focused scene shows its token file importer.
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
                Label("Token...", systemImage: "person.crop.circle")
            }
            .keyboardShortcut("I")
            .disabled(showTokenFileImporter == nil)

            #if DEBUG
            Divider()

            effectButton("Sphere", systemImage: "circle", effect: .sphere, shortcut: "O")
            effectButton("Emanation", systemImage: "smallcircle.filled.circle", effect: .emanation, shortcut: "E")
            effectButton("Cylinder", systemImage: "cylinder", effect: .cylinder, shortcut: "Y")
            effectButton("Cube", systemImage: "cube", effect: .cube, shortcut: "U")
            effectButton("Line", systemImage: "line.diagonal", effect: .line, shortcut: "L")
            effectButton("Line of Sight", systemImage: "eye", effect: .lineOfSight, shortcut: "I")
            effectButton("Cone", systemImage: "cone", effect: .cone, shortcut: "C")
            #endif
        }
    }

    #if DEBUG
    /// Button choosing an area of effect to insert.
    /// - Parameters:
    ///   - title: Title of the button.
    ///   - systemImage: Name of the system image for the button.
    ///   - effect: Area of effect to choose.
    ///   - shortcut: Key that chooses it, with no modifiers.
    /// - Returns: Button.
    private func effectButton(
        _ title: LocalizedStringKey,
        systemImage: String,
        effect: Effect,
        shortcut: KeyEquivalent,
    ) -> some View {
        Button {
            editor?.tool = .effect
            editor?.effect = effect
        } label: {
            Label(title, systemImage: systemImage)
        }
        .keyboardShortcut(shortcut, modifiers: [])
        .disabled(editor == nil)
    }
    #endif
}
