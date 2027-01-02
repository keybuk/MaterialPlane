//
//  CreatureBrowser.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import SwiftUI

/// Creatures of the Library, in a list beside the stat block of the one selected.
///
/// A creature can be dragged from the list onto the map of a dungeon.
struct CreatureBrowser: View {
    /// Edition of the creatures listed.
    @AppStorage("CreatureBrowser.edition") private var edition: Edition = .modern

    /// Text that the names of the creatures listed contain, or empty to list them all.
    @State private var searchText = ""

    /// Creature selected in the list, whose stat block is shown.
    @State private var selection: Creature?

    var body: some View {
        HStack(spacing: 0) {
            CreatureList(searchText: searchText, searchClassic: edition == .legacy, selection: $selection)
                .frame(width: 280)

            Divider()

            Group {
                if let selection {
                    ScrollView {
                        CreatureView(creature: selection)
                    }
                } else {
                    ContentUnavailableView("No creature selected", systemImage: "pawprint")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .searchable(text: $searchText)
        .toolbar {
            ToolbarItem {
                Menu("Filter", systemImage: "line.3.horizontal.decrease") {
                    Picker("Edition", selection: $edition) {
                        Text(Edition.modern.name())
                            .tag(Edition.modern)
                        Text(Edition.legacy.name())
                            .tag(Edition.legacy)
                    }
                    .pickerStyle(.inline)
                }
                .menuIndicator(.hidden)
            }
        }
    }
}

#Preview(traits: .library) {
    CreatureBrowser()
}
