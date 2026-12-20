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
    @Query private var creatureIndexes: [CreatureIndex]

    /// Initialize a creature list.
    ///
    /// - Parameters:
    ///   - searchText: Text to search for.
    ///   - searchClassic: Whether classic sources should be searched instead of modern.
    init(searchText: String, searchClassic: Bool) {
        self.searchText = searchText
        self.searchClassic = searchClassic

        let searchPredicate = #Predicate<CreatureIndex> {
            if !searchText.isEmpty {
                $0.name.localizedStandardContains(searchText)
            } else {
                true
            }
        }
        // Predicates can't reference static properties, so capture the format and sources as local values.
        let currentFormat = ContentIndex.currentFormat
        let importedPredicate = #Predicate<CreatureIndex> {
            ($0.contentIndex?.isImported ?? false) && ($0.contentIndex?.format ?? 0) == currentFormat
        }
        let classicSources = Creature.classicSources
        let classicSourcesPredicate = #Predicate<CreatureIndex> {
            classicSources.contains($0.source)
        }
        let modernSourcesPredicate = #Predicate<CreatureIndex> {
            !classicSources.contains($0.source)
        }
        let predicate = #Predicate<CreatureIndex> {
            searchPredicate.evaluate($0)
                && importedPredicate.evaluate($0)
                && (searchClassic ? classicSourcesPredicate.evaluate($0) : modernSourcesPredicate.evaluate($0))
        }

        _creatureIndexes = Query(
            filter: predicate,
            sort: [SortDescriptor(\.name)],
        )
    }

    var body: some View {
        List {
            ForEach(creatureIndexes) { creatureIndex in
                CreatureRow(creature: creatureIndex.creature)
                    .draggable(creatureIndex.creature) {
                        Image(nsImage: creatureIndex.creature.tokenImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 50 * CGFloat(creatureIndex.creature.gridSquares),
                                   height: 50 * CGFloat(creatureIndex.creature.gridSquares))
                    }
            }
        }
    }
}

#Preview("Modern", traits: .contentIndex) {
    CreatureList(searchText: "", searchClassic: false)
}

#Preview("Legacy", traits: .contentIndex) {
    CreatureList(searchText: "", searchClassic: true)
}
