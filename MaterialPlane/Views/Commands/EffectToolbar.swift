//
//  EffectToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI

struct EffectToolbar: ToolbarContent {
    @Binding var selectedTool: Tool

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .principal) {
            Picker("Area of Effect", selection: $selectedTool) {
                Label("Sphere", systemImage: "circle")
                    .tag(Tool.effect(.sphere))
                    .help("Add a Sphere area effect")

                Label("Emanation", systemImage: "smallcircle.filled.circle")
                    .tag(Tool.effect(.emanation))
                    .help("Add an Emanation area effect")

                Label("Cylinder", systemImage: "cylinder")
                    .tag(Tool.effect(.cylinder))
                    .help("Add a Cylinder area effect")

                Label("Cube", systemImage: "cube")
                    .tag(Tool.effect(.cube))
                    .help("Add a Cube area effect")

                Label("Line", systemImage: "line.diagonal")
                    .tag(Tool.effect(.line))
                    .help("Add a Line area effect")

                Label("Line of Sight", systemImage: "eye")
                    .tag(Tool.effect(.lineOfSight))
                    .help("Add a Line of Sight area effect")

                Label("Cone", systemImage: "cone")
                    .tag(Tool.effect(.cone))
                    .help("Add a Cone area effect")
            }
            .pickerStyle(.segmented)
        }
    }
}

#Preview {
    @Previewable @State var selectedTool: Tool = .select
    NavigationView {}
        .toolbar {
            EffectToolbar(selectedTool: $selectedTool)
        }
}
