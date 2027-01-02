//
//  CreatureView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/3/26.
//

import FifthEdition
import FifthEditionUI
import SwiftUI

/// View showing a creature's stat block.
struct CreatureView: View {
    /// Creature to display.
    private let creature: Creature

    /// Reference that was tapped, shown in a popover.
    /// Roll that was tapped, shown in a popover.
    /// Where the popover for a tapped reference or roll is attached.
    @State private var tappedReference: MarkupReference?
    @State private var tappedRoll: MarkupRoll?
    @State private var anchor: PopoverAttachmentAnchor = .rect(.bounds)

    /// Initialize a creature view.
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
        .onOpenReference { reference, location in
            tappedReference = reference
            anchor = if let location { .rect(.rect(CGRect(origin: location, size: .zero))) } else { .rect(.bounds) }
        }
        .onRoll { roll, location in
            tappedRoll = roll
            anchor = if let location { .rect(.rect(CGRect(origin: location, size: .zero))) } else { .rect(.bounds) }
        }
        .popover(item: $tappedReference, attachmentAnchor: anchor) { reference in
            Text(verbatim: String(describing: reference))
                .monospaced()
                .padding()
        }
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
        CreatureView(creature: Creature.preview("Adult Red Tape Dragon", source: "XMF"))
    }
}

#Preview("Legacy") {
    ScrollView {
        CreatureView(creature: Creature.preview("Adult Red Tape Dragon", source: "MF"))
    }
}
