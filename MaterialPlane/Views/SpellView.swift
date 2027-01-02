//
//  SpellView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import FifthEditionUI
import SwiftUI

/// View showing a spell's stats and description.
struct SpellView: View {
    /// Spell to display.
    private let spell: Spell

    /// Where the popover for a tapped reference is attached.
    @State private var anchor: PopoverAttachmentAnchor = .rect(.bounds)

    /// Reference that was tapped, shown in a popover.
    @State private var tappedReference: MarkupReference?

    /// Initialize a spell view.
    ///
    /// - Parameter spell: Spell to display.
    init(spell: Spell) {
        self.spell = spell
    }

    var body: some View {
        VStack(alignment: .leading) {
            SpellStats(spell: spell)
            SpellEntries(spell: spell)
        }
        .tint(spell.edition == .modern ? .statBlock : .legacyStatBlock)
        .padding()
        .textSelection(.enabled)
        .onOpenReference { reference, location in
            tappedReference = reference
            anchor = if let location { .rect(.rect(CGRect(origin: location, size: .zero))) } else { .rect(.bounds) }
        }
        .popover(item: $tappedReference, attachmentAnchor: anchor) { reference in
            Text(verbatim: String(describing: reference))
                .monospaced()
                .padding()
        }
    }
}

#Preview("Modern") {
    ScrollView {
        SpellView(spell: Spell.preview("Eviction Notice", source: "XTH"))
    }
}

#Preview("Legacy") {
    ScrollView {
        SpellView(spell: Spell.preview("Eviction Notice", source: "TH"))
    }
}
