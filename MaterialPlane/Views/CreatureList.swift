//
//  CreatureList.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import FifthEdition
import SwiftData
import SwiftUI

/// List of imported creatures, filtered by a search.
struct CreatureList: View {
    /// Model context holding the imported content.
    @Environment(\.modelContext) private var modelContext

    /// Text to search for.
    private let searchText: String

    /// Whether classic sources should be searched instead of modern.
    private let searchClassic: Bool

    /// Identifier of the source whose creatures are listed, or `nil` to list those of every source.
    private let source: String?

    /// Creature selected in the list, or `nil` for a list whose creatures can't be selected.
    private let selection: Binding<Creature?>?

    /// Creatures matching the search.
    @Query private var entityIndexes: [EntityIndex]

    /// Initialize a creature list.
    ///
    /// A source is of one edition, so a list of the creatures of a source doesn't use `searchClassic`.
    /// - Parameters:
    ///   - searchText: Text to search for.
    ///   - searchClassic: Whether classic sources should be searched instead of modern.
    ///   - source: Identifier of the source whose creatures are listed, or `nil` to list those of every source.
    ///   - selection: Creature selected in the list, or `nil` for a list whose creatures can't be selected.
    init(searchText: String, searchClassic: Bool, source: String? = nil, selection: Binding<Creature?>? = nil) {
        self.searchText = searchText
        self.searchClassic = searchClassic
        self.source = source
        self.selection = selection

        _entityIndexes = if let source {
            Query(EntityIndex.fetchDescriptor(entity: .creature, source: source, searchText: searchText))
        } else {
            Query(EntityIndex.fetchDescriptor(
                entity: .creature,
                edition: searchClassic ? .legacy : .modern,
                searchText: searchText,
            ))
        }
    }

    var body: some View {
        List(selection: selection) {
            ForEach(entityIndexes) { entityIndex in
                // Content of a source in the current format decodes, so a creature that doesn't is left out.
                if let creature = try? entityIndex.content(as: Creature.self) {
                    CreatureRow(creature: creature)
                        .tag(creature)
                        .draggable(creature) {
                            Image(nsImage: creature.tokenImage)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 50 * CGFloat(creature.gridSquares),
                                       height: 50 * CGFloat(creature.gridSquares))
                        }
                }
            }
        }
    }
}

#Preview("Modern", traits: .library) {
    CreatureList(searchText: "", searchClassic: false)
}

#Preview("Legacy", traits: .library) {
    CreatureList(searchText: "", searchClassic: true)
}

#Preview("Source", traits: .library) {
    CreatureList(searchText: "", searchClassic: false, source: "XMF")
}
