//
//  DungeonInspector.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import Algorithms
import FifthEdition
import OrderedCollections
import SwiftUI

struct DungeonInspector: View {
    /// Dungeon to inspect.
    private let dungeon: Dungeon

    /// Initialize a dungeon inspector.
    ///
    /// - Parameter dungeon: Dungeon to inspect.
    init(dungeon: Dungeon) {
        self.dungeon = dungeon
    }

    var body: some View {
        let creatures = dungeon.selection
            .compactMap { dungeon.tokens[$0]?.creature }
            .uniqued()
            .sorted { $0.name < $1.name }

        ScrollView {
            ForEach(creatures, id: \.self) { creature in
                CreatureView(creature: creature)
            }
        }
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    DungeonInspector(dungeon: dungeon)
}
