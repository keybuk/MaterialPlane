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

    /// Creatures matching the search.
    @Query private var entityIndexes: [EntityIndex]

    /// Initialize a creature list.
    ///
    /// - Parameters:
    ///   - searchText: Text to search for.
    ///   - searchClassic: Whether classic sources should be searched instead of modern.
    init(searchText: String, searchClassic: Bool) {
        self.searchText = searchText
        self.searchClassic = searchClassic

        _entityIndexes = Query(EntityIndex.fetchDescriptor(
            entity: .creature,
            edition: searchClassic ? .legacy : .modern,
            searchText: searchText,
        ))
    }

    var body: some View {
        List {
            ForEach(entityIndexes) { entityIndex in
                // Content of a source in the current format decodes, so a creature that doesn't is left out.
                if let creature = try? entityIndex.content(as: Creature.self) {
                    CreatureRow(creature: creature)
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
