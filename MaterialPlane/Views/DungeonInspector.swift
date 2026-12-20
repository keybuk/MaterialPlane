//
//  DungeonInspector.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import FifthEdition
import SwiftUI

/// Inspector showing the creatures of the selected tokens.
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
        ScrollView {
            ForEach(dungeon.selectedCreatures, id: \.self) { creature in
                CreatureView(creature: creature)
            }
        }
    }
}

#Preview {
    @Previewable @State var dungeon = Dungeon()
    DungeonInspector(dungeon: dungeon)
}
