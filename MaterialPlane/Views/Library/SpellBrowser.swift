//
//  SpellBrowser.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import SwiftUI

/// Spells of the Library, in a list beside the stats and description of the one selected.
struct SpellBrowser: View {
    /// Edition of the spells listed.
    @AppStorage("SpellBrowser.edition") private var edition: Edition = .modern

    /// Source whose spells are listed, or `nil` to list those of every source of the edition.
    private let source: Source?

    /// Text that the names of the spells listed contain, or empty to list them all.
    @State private var searchText = ""

    /// Spell selected in the list, whose stats and description are shown.
    @State private var selection: Spell?

    /// Initialize a spell browser.
    /// - Parameter source: Source whose spells are listed, or `nil` to list those of every source of the edition.
    init(source: Source? = nil) {
        self.source = source
    }

    var body: some View {
        HStack(spacing: 0) {
            SpellList(searchText: searchText, edition: edition, source: source?.identifier, selection: $selection)
                .frame(width: 280)

            Divider()

            Group {
                if let selection {
                    ScrollView {
                        SpellView(spell: selection)
                    }
                } else {
                    ContentUnavailableView("No spell selected", systemImage: "sparkles")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .searchable(text: $searchText)
        .toolbar {
            // A source is of one edition, so there is nothing to filter its spells by.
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
    SpellBrowser()
}

#Preview("Source", traits: .library) {
    SpellBrowser(source: Source(name: "Tenant's Handbook (2024)", identifier: "XTH", kind: .book(.core)))
}
