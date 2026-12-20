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
    /// Creature to display.
    private let creature: Creature

    @State private var tappedReference: MarkupReference?
    @State private var tappedRoll: MarkupRoll?
    @State private var anchor: PopoverAttachmentAnchor = .rect(.bounds)

    /// Initialize an creature view.
    ///
    /// - Parameter creature: Creature to display.
    init(creature: Creature) {
        self.creature = creature
    }

    var body: some View {
        VStack(alignment: .leading) {
            // TODO: Remove edition: once creature.inferredEdition works.
            CreatureStats(creature: creature, edition: creature.edition)
            CreatureEntries(creature: creature, edition: creature.edition)
        }
        .tint(creature.edition == .modern ? .statBlock : .legacyStatBlock)
        .padding()
        .textSelection(.enabled)
        .onOpenReference(perform: { reference, location in
            tappedReference = reference
            anchor = if let location { .rect(.rect(CGRect(origin: location, size: .zero))) } else { .rect(.bounds) }
        })
        .onRoll { roll, location in
            tappedRoll = roll
            anchor = if let location { .rect(.rect(CGRect(origin: location, size: .zero))) } else { .rect(.bounds) }
        }
        .popover(item: $tappedReference, attachmentAnchor: anchor, content: { reference in
            Text(verbatim: String(describing: reference))
                .monospaced()
                .padding()
        })
        .popover(item: $tappedRoll, attachmentAnchor: anchor) { roll in
            if let dice = creature.dice(for: roll) {
                if case let .hitPoints(_, given) = roll {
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
        CreatureView(creature: Creature.preview("Adult Red Dragon", source: "XMM"))
    }
}

#Preview("Legacy") {
    ScrollView {
        CreatureView(creature: Creature.preview("Adult Red Dragon", source: "MM"))
    }
}
