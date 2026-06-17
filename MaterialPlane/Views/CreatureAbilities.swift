//
//  CreatureAbilities.swift
//  FifthEdition
//
//  Created by Scott James Remnant on 6/9/26.
//

import FifthEdition
import SwiftUI

struct CreatureAbilities: View {
    static let textVerticalPadding: CGFloat = 4

    let creature: Creature

    var body: some View {
        ViewThatFits(in: .horizontal) {
            // Book style: 3x2 with physical scores on top.
            HStack(alignment: .firstTextBaseline) {
                Grid(horizontalSpacing: 0, verticalSpacing: 1) {
                    header
                    scores(for: .strength)
                    scores(for: .intelligence)
                }

                Grid(horizontalSpacing: 0, verticalSpacing: 1) {
                    header
                    scores(for: .dexterity)
                    scores(for: .wisdom)
                }

                Grid(horizontalSpacing: 0, verticalSpacing: 1) {
                    header
                    scores(for: .constitution)
                    scores(for: .charisma)
                }
            }

            // D&D Beyond style: 2x3 with physical scores on left.
            HStack(alignment: .firstTextBaseline) {
                Grid(horizontalSpacing: 0, verticalSpacing: 1) {
                    header
                    scores(for: .strength)
                    scores(for: .dexterity)
                    scores(for: .constitution)
                }

                Grid(horizontalSpacing: 0, verticalSpacing: 1) {
                    header
                    scores(for: .intelligence)
                    scores(for: .wisdom)
                    scores(for: .charisma)
                }
            }
        }
    }

    var header: some View {
        GridRow {
            Color.clear
                .gridCellColumns(2)
                .gridCellUnsizedAxes([.horizontal, .vertical])
            Text("MOD")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("SAVE")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    func scores(for ability: Ability) -> some View {
        GridRow {
            let (color, modifierColor): (Color, Color) = ability.group == .physical
            ? (.abilityPhysical, .abilityPhysicalModifier)
            : (.abilityMental, .abilityMentalModifier)

            Text("\(ability.shortValue.localizedUppercase)")
                .fontWeight(.bold)
                .foregroundStyle(.tint)
                .fixedSize()
                .padding([.top, .bottom], Self.textVerticalPadding)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(color)

            let abilityScore = creature.abilities[ability]
            let abilityModifier = creature[ability]
            let isSpecial = (abilityScore != nil) != (abilityModifier != nil)

            Text("\(abilityScore, default: "—")")
                .padding([.top, .bottom], Self.textVerticalPadding)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(isSpecial ? modifierColor : color)
                .gridCellColumns(isSpecial ? 2 : 1)

            if !isSpecial {
                Text("\(abilityModifier, default: "—")")
                    .padding([.top, .bottom], Self.textVerticalPadding)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(modifierColor)
            }

            Text("\(creature[savingThrow: ability], default: "—")")
                .padding([.top, .bottom], 2)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(modifierColor)
        }
    }
}

#Preview("Dragon") {
    let creature = Creature(
        name: "Adult Red Dragon",
        source: "XMM",
        size: [.huge],
        type: [.dragon],
        abilities: [
            .strength: 27,
            .dexterity: 10,
            .constitution: 25,
            .intelligence: 16,
            .wisdom: 13,
            .charisma: 23,
        ],
        savingThrows: [
            .dexterity: 6,
            .wisdom: 7,
        ],
    )

    ScrollView {
        CreatureAbilities(creature: creature)
            .tint(.creatureTint)
            .padding()
    }
}

#Preview("Special") {
    let creature = Creature(
        name: "Nameless Thing",
        source: "TLotRR",
        size: [.huge, .gargantuan],
        type: [.monstrosity],
        abilities: [
            .strength: "See Table 06",
            .dexterity: "See Table 06",
            .constitution: "See Table 06",
            .intelligence: 1,
            .wisdom: 7,
            .charisma: 3,
        ],
        savingThrows: [
            .dexterity: "your Wisdom modifier",
        ],
    )

    ScrollView {
        CreatureAbilities(creature: creature)
            .tint(.creatureTint)
            .padding()
    }
}
