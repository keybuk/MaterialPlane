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

    @State private var tappedReference: MarkupReference?
    @State private var tappedRoll: MarkupRoll?
    @State private var anchor: PopoverAttachmentAnchor = .rect(.bounds)

    var body: some View {
        Group {
            switch creature.edition {
            case .modern:
                VStack(alignment: .leading) {
                    CreatureStats(creature: creature)
                    CreatureEntries(creature: creature)
                }
                .tint(.statBlock)
            case .legacy:
                VStack(alignment: .leading) {
                    LegacyCreatureStats(creature: creature)
                    LegacyCreatureEntries(creature: creature)
                }
                .tint(.legacyStatBlock)
            }
        }
        .padding()
        .textSelection(.enabled)
        .onOpenReference(perform: { reference, location in
            tappedReference = reference
            anchor = location.map { .rect(.rect(CGRect(origin: $0, size: .zero))) } ?? .rect(.bounds)
        })
        .onRoll { roll, location in
            tappedRoll = roll
            anchor = location.map { .rect(.rect(CGRect(origin: $0, size: .zero))) } ?? .rect(.bounds)
        }
        .popover(item: $tappedReference, attachmentAnchor: anchor, content: { reference in
            Text(verbatim: String(describing: reference))
                .monospaced()
                .padding()
        })
        .popover(item: $tappedRoll, attachmentAnchor: anchor) { roll in
            if let dice = creature.dice(for: roll) {
                if case let .hitPoints(notation, given) = roll {
                    DiceView(dice, value: given)
                        .padding()
                } else {
                    DiceView(dice)
                        .padding()
                }
            } else {
                ContentUnavailableView("Dice can't be rolled", systemImage: "dice")
            }
        }
    }
}

#Preview("Modern") {
    ScrollView {
        CreatureView(creature: PreviewContent.creature("Adult Red Dragon", source: "XMM"))
    }
}

#Preview("Legacy") {
    ScrollView {
        CreatureView(creature: PreviewContent.creature("Adult Red Dragon", source: "MM"))
    }
}
