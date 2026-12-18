//
//  CreatureView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/3/26.
//

import FifthEdition
import FifthEditionUI
import SwiftUI

struct CreatureView: View {
    let creature: Creature

    var body: some View {
        switch creature.edition {
        case .modern:
            CreatureStats(creature: creature)
                .tint(.statBlock)
        case .legacy:
            LegacyCreatureStats(creature: creature)
                .tint(.legacyStatBlock)
        }
    }
}

#Preview("Modern") {
    let creature = Creature(name: "Adult Red Dragon",
                            source: "XMM",
                            size: [.huge],
                            type: [.dragon])

    ScrollView {
        CreatureView(creature: creature)
    }
}

#Preview("Legacy") {
    let creature = Creature(name: "Adult Red Dragon",
                            source: "MM",
                            size: [.huge],
                            type: [.dragon])

    ScrollView {
        CreatureView(creature: creature)
    }
}
