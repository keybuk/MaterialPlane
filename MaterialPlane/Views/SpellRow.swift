//
//  SpellRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/2/27.
//

import FifthEdition
import FifthEditionUI
import SwiftUI

/// Row showing a spell's name, level and school.
struct SpellRow: View {
    /// Spell to display.
    private let spell: Spell

    /// Initialize a spell row.
    ///
    /// - Parameter spell: Spell to display.
    init(spell: Spell) {
        self.spell = spell
    }

    var body: some View {
        VStack(alignment: .leading) {
            Text(spell.name)
                .font(.headline)

            // A cantrip is named after its school, as in "Enchantment Cantrip".
            Group {
                if spell.level == 0 {
                    Text("\(spell.school, style: .default) \(spell.level, format: .spellLevel(), style: .default)")
                } else {
                    Text("\(spell.level, format: .spellLevel(), style: .default) \(spell.school, style: .default)")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    SpellRow(spell: Spell.preview("Eviction Notice", source: "XTH"))
        .padding()
}

#Preview("Cantrip") {
    SpellRow(spell: Spell.preview("Mild Rebuke", source: "XTH"))
        .padding()
}
