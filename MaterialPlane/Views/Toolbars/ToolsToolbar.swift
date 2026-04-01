//
//  ToolsToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import SwiftUI

struct ToolsToolbar: ToolbarContent {
    @Binding var editor: Editor

    var body: some ToolbarContent {
        // .principal is placed in the middle of the view, and moved to the right to make room for .secondaryAction,
        // while remaining visible. If there isn't room, toolbar icons appear in the >> menu, not just menu items.
        ToolbarItemGroup(placement: .principal) {
            Picker("Tools", selection: $editor.tool) {
                Label("Select", systemImage: "pointer.arrow")
                    .tag(Editor.Tool.select)
                    .help("Select Tokens")

                Label("Hand", systemImage: "hand.raised.fill")
                    .tag(Editor.Tool.hand)
                    .help("Pan The Map")

                #if DEBUG
                Label("Effect", systemImage: "circle.badge.plus")
                    .tag(Editor.Tool.effect)
                    .help("Area of Effect")

                Label("Measure", systemImage: "ruler.fill")
                    .tag(Editor.Tool.measure)
                    .help("Measure Distances")
                #endif

                Label("Grid", systemImage: "grid")
                    .tag(Editor.Tool.grid)
                    .help("Scale Map to Grid")

                #if DEBUG
                Label("Room", systemImage: "square.split.bottomrightquarter.fill")
                    .tag(Editor.Tool.room)
                    .help("Create Rooms")
                #endif
            }
            .pickerStyle(.segmented)
        }
    }
}

#Preview {
    @Previewable @State var editor = Editor(role: .dungeonMaster)
    NavigationView {}
        .toolbar {
            ToolsToolbar(editor: $editor)
        }
}
