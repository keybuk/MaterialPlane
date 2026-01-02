//
//  CreatureList.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import SwiftData
import SwiftUI

struct CreatureList: View {
    @Environment(\.dungeon) private var dungeon
    @Environment(\.modelContext) private var modelContext

    let searchText: String

    @Query private var creatureIndexes: [CreatureIndex]

    init(searchText: String) {
        let predicate = #Predicate<CreatureIndex> { creatureIndex in
            (!searchText.isEmpty ? creatureIndex.name.localizedStandardContains(searchText) : true) &&
                (creatureIndex.contentIndex?.isImported ?? false) &&
                (creatureIndex.source == "XDMG" || creatureIndex.source == "XMM" || creatureIndex.source == "XPHB")
        }

        _creatureIndexes = Query(
            filter: predicate,
            sort: [SortDescriptor(\.name)],
        )

        self.searchText = searchText
    }

    var body: some View {
        List {
            ForEach(creatureIndexes) { creatureIndex in
                CreatureRow(creature: creatureIndex.creature)
            }
        }
    }
}

#Preview {
    CreatureList(searchText: "")
}
