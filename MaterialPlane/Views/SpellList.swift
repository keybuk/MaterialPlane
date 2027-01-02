//
//  SpellList.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import SwiftData
import SwiftUI

/// List of imported spells, filtered by a search.
struct SpellList: View {
    /// Spell selected in the list.
    private let selection: Binding<Spell?>

    /// Spells matching the search.
    @Query private var entityIndexes: [EntityIndex]

    /// Initialize a spell list.
    ///
    /// A source is of one edition, so a list of the spells of a source doesn't use `edition`.
    /// - Parameters:
    ///   - searchText: Text to search for.
    ///   - edition: Edition of the spells listed.
    ///   - source: Identifier of the source whose spells are listed, or `nil` to list those of every source.
    ///   - selection: Spell selected in the list.
    init(searchText: String, edition: Edition, source: String? = nil, selection: Binding<Spell?>) {
        self.selection = selection

        _entityIndexes = if let source {
            Query(EntityIndex.fetchDescriptor(entity: .spell, source: source, searchText: searchText))
        } else {
            Query(EntityIndex.fetchDescriptor(entity: .spell, edition: edition, searchText: searchText))
        }
    }

    var body: some View {
        List(selection: selection) {
            ForEach(entityIndexes) { entityIndex in
                // Content of a source in the current format decodes, so a spell that doesn't is left out.
                if let spell = try? entityIndex.content(as: Spell.self) {
                    SpellRow(spell: spell)
                        .tag(spell)
                }
            }
        }
    }
}

#Preview("Modern", traits: .library) {
    SpellList(searchText: "", edition: .modern, selection: .constant(nil))
}

#Preview("Legacy", traits: .library) {
    SpellList(searchText: "", edition: .legacy, selection: .constant(nil))
}

#Preview("Source", traits: .library) {
    SpellList(searchText: "", edition: .modern, source: "XTH", selection: .constant(nil))
}
