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

    /// Source whose creatures are listed, or `nil` to list those of every source of the edition.
    private let source: Source?

    /// Text that the names of the creatures listed contain, or empty to list them all.
    @State private var searchText = ""

    /// Creature selected in the list, whose stat block is shown.
    @State private var selection: Creature?

    /// Initialize a creature browser.
    /// - Parameter source: Source whose creatures are listed, or `nil` to list those of every source of the edition.
    init(source: Source? = nil) {
        self.source = source
    }

    var body: some View {
        HStack(spacing: 0) {
            CreatureList(
                searchText: searchText,
                searchClassic: edition == .legacy,
                source: source?.identifier,
                selection: $selection,
            )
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
            // A source is of one edition, so there is nothing to filter its creatures by.
            if source == nil {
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
}

#Preview(traits: .library) {
    CreatureBrowser()
}

#Preview("Source", traits: .library) {
    CreatureBrowser(source: Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core)))
}
