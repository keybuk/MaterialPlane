//
//  EncounterList.swift
//  MaterialPlane
//

import OrderedCollections
import SwiftUI

/// List of the creatures in a dungeon, in initiative order.
struct EncounterList: View {
    let dungeon: Dungeon

    /// Selection of the list, kept the same as the selection of tokens in the dungeon.
    private var selection: Binding<Set<Dungeon.Key>> {
        Binding {
            Set(dungeon.selection)
        } set: { newSelection in
            // Keep the order of tokens already selected, and add newly selected tokens in encounter order.
            var selection = dungeon.selection.filter { newSelection.contains($0) }
            selection.append(contentsOf: dungeon.encounterOrder.filter { newSelection.contains($0) })
            dungeon.select(selection)
        }
    }

    var body: some View {
        let outOfOrder = dungeon.outOfOrderInitiatives

        List(selection: selection) {
            ForEach(dungeon.encounterOrder, id: \.self) { key in
                EncounterRow(dungeon: dungeon, key: key, isOutOfOrder: outOfOrder.contains(key))
            }
            .onMove { source, destination in
                dungeon.moveInitiativeOrder(fromOffsets: source, toOffset: destination)
            }
        }
        .overlay {
            if dungeon.tokens.isEmpty {
                ContentUnavailableView("No Creatures",
                                       systemImage: "person.3",
                                       description: Text("Creatures on the map appear here."))
            }
        }
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    EncounterList(dungeon: dungeon)
}
