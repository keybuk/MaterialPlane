//
//  ToolsToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI

struct ToolsToolbar: ToolbarContent {
    @Binding var selectedTool: Tool

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .principal) {
            Picker("Tools", selection: $selectedTool) {
                Label("Select", systemImage: "pointer.arrow")
                    .tag(Tool.select)
                    .help("Select Tokens")

                Label("Hand", systemImage: "hand.raised.fill")
                    .tag(Tool.hand)
                    .help("Pan The Map")

                Label("Grid", systemImage: "grid")
                    .tag(Tool.grid)
                    .help("Scale Map to Grid")

                #if DEBUG
                Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                    .tag(Tool.room)
                    .help("Create Rooms")

                Label("Measure", systemImage: "ruler.fill")
                    .tag(Tool.measure)
                    .help("Measure Distances")
                #endif
            }
            .pickerStyle(.segmented)
        }
    }
}

#Preview {
    @Previewable @State var selectedTool: Tool = .select
    NavigationView {}
        .toolbar {
            ToolsToolbar(selectedTool: $selectedTool)
        }
}
