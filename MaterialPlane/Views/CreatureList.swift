//
//  CreatureList.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import FifthEdition
import SwiftData
import SwiftUI

struct CreatureList: View {
    @Environment(\.modelContext) private var modelContext

    let searchText: String
    let searchClassic: Bool
    @Binding var selection: CreatureIndex?

    @Query private var creatureIndexes: [CreatureIndex]

    init(searchText: String, searchClassic: Bool, selection: Binding<CreatureIndex?> = .constant(nil)) {
        self.searchText = searchText
        self.searchClassic = searchClassic
        _selection = selection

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
        List(selection: $selection) {
            ForEach(creatureIndexes) { creatureIndex in
                CreatureRow(creature: creatureIndex.creature)
                    .tag(creatureIndex)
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
