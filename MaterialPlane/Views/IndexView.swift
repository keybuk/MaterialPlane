//
//  IndexView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/15/26.
//

import FifthEdition
import SwiftData
import SwiftUI

struct IndexView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [
        SortDescriptor(\CreatureIndex.source),
        SortDescriptor(\CreatureIndex.name),
    ])
    var creatureIndexes: [CreatureIndex]

    @State private var selectedSource: String?
    @State private var selectedCreature: CreatureIndex?

    var creatureBySource: [String: [CreatureIndex]] {
        Dictionary(grouping: creatureIndexes, by: { $0.source })
//            .mapValues { indexes in
//                indexes.sorted { $0.creature.page ?? .number(0) < $1.creature.page ?? .number(0) }
//            }
    }

    var body: some View {
        NavigationSplitView {
            List(creatureBySource.keys.sorted(), id: \.self, selection: $selectedSource) { source in
                NavigationLink(value: source) {
                    Text("\(source)")
                }
            }
        } content: {
            if let selectedSource {
                List(creatureBySource[selectedSource]!, selection: $selectedCreature) { creatureIndex in
                    NavigationLink(value: creatureIndex) {
                        CreatureRow(creature: creatureIndex.creature)
                    }
                }
            }
        } detail: {
            if let selectedCreature {
                ScrollView {
                    CreatureView(creature: selectedCreature.creature)
                }
            }
        }
    }
}

#Preview {
    IndexView()
}
