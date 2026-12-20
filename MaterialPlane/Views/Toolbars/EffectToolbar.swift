//
//  EffectToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI

/// Toolbar picker of the area of effect.
struct EffectToolbar: ToolbarContent {
    /// Editor modified by the toolbar buttons.
    @Binding private var editor: Editor

    /// Initialize a toolbar that modifies an editor.
    ///
    /// - Parameter editor: Binding to the editor to modify.
    init(editor: Binding<Editor>) {
        _editor = editor
    }

    var body: some ToolbarContent {
        // .secondaryAction is placed in the middle of the view to the left of .primaryAction and .principal.
        ToolbarItemGroup(placement: .secondaryAction) {
            Picker("Area of Effect", selection: $editor.effect) {
                effectLabel("Sphere", systemImage: "circle", effect: .sphere, help: "Add a Sphere area effect")
                effectLabel(
                    "Emanation",
                    systemImage: "smallcircle.filled.circle",
                    effect: .emanation,
                    help: "Add an Emanation area effect",
                )
                effectLabel("Cylinder", systemImage: "cylinder", effect: .cylinder, help: "Add a Cylinder area effect")
                effectLabel("Cube", systemImage: "cube", effect: .cube, help: "Add a Cube area effect")
                effectLabel("Line", systemImage: "line.diagonal", effect: .line, help: "Add a Line area effect")
                effectLabel(
                    "Line of Sight",
                    systemImage: "eye",
                    effect: .lineOfSight,
                    help: "Add a Line of Sight area effect",
                )
                effectLabel("Cone", systemImage: "cone", effect: .cone, help: "Add a Cone area effect")
            }
            .pickerStyle(.segmented)
        }
    }

    /// Label for an area of effect in the picker.
    /// - Parameters:
    ///   - title: Title of the label.
    ///   - systemImage: Name of the system image for the label.
    ///   - effect: Area of effect the label picks.
    ///   - help: Help text for the label.
    /// - Returns: Tagged label.
    private func effectLabel(
        _ title: LocalizedStringKey,
        systemImage: String,
        effect: Effect,
        help: LocalizedStringKey,
    ) -> some View {
        Label(title, systemImage: systemImage)
            .tag(effect)
            .help(help)
    }
}

#Preview {
    @Previewable @State var editor = Editor()
    NavigationView {}
        .toolbar {
            EffectToolbar(editor: $editor)
        }
}
