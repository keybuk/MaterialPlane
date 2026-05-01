//
//  GridToolbar.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/5/26.
//

import SwiftUI

struct GridToolbar: ToolbarContent {
    @Binding var editor: Editor

    var body: some ToolbarContent {
        // .secondaryAction is placed in the middle of the view to the left of .primaryAction and .principal
        ToolbarItemGroup(placement: .secondaryAction) {
            Button {
                if editor.gridMultiple > 1 {
                    editor.gridMultiple -= 1
                }
            } label: {
                Label("Decrease", systemImage: "minus")
            }
            .help("Decrease Grid")

            Text(
                "\(editor.gridMultiple * Dungeon.physicalGridSize, format: .number.rounded(rule: .up, increment: 1)) ft",
            )

            Button {
                if editor.gridMultiple < 5 {
                    editor.gridMultiple += 1
                }
            } label: {
                Label("Increase", systemImage: "plus")
            }
            .help("Increase Grid")
        }
    }
}

#Preview {
    @Previewable @State var editor = Editor()
    NavigationView {}
        .toolbar {
            GridToolbar(editor: $editor)
        }
}
