//
//  EffectToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI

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
        // .secondaryAction is placed in the middle of the view to the left of .primaryAction and .principal
        ToolbarItemGroup(placement: .secondaryAction) {
            Picker("Area of Effect", selection: $editor.effect) {
                Label("Sphere", systemImage: "circle")
                    .tag(Effect.sphere)
                    .help("Add a Sphere area effect")

                Label("Emanation", systemImage: "smallcircle.filled.circle")
                    .tag(Effect.emanation)
                    .help("Add an Emanation area effect")

                Label("Cylinder", systemImage: "cylinder")
                    .tag(Effect.cylinder)
                    .help("Add a Cylinder area effect")

                Label("Cube", systemImage: "cube")
                    .tag(Effect.cube)
                    .help("Add a Cube area effect")

                Label("Line", systemImage: "line.diagonal")
                    .tag(Effect.line)
                    .help("Add a Line area effect")

                Label("Line of Sight", systemImage: "eye")
                    .tag(Effect.lineOfSight)
                    .help("Add a Line of Sight area effect")

                Label("Cone", systemImage: "cone")
                    .tag(Effect.cone)
                    .help("Add a Cone area effect")
            }
            .pickerStyle(.segmented)
        }
    }
}

#Preview {
    @Previewable @State var editor = Editor()
    NavigationView {}
        .toolbar {
            EffectToolbar(editor: $editor)
        }
}
