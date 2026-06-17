//
//  CreatureAbilitiesLegacy.swift
//  FifthEdition
//
//  Created by Scott James Remnant on 6/9/26.
//

import FifthEdition
import SwiftUI

struct CreatureAbilitiesLegacy: View {
    let creature: Creature

    var body: some View {
        Grid {
            GridRow {
                ForEach(Ability.allCases, id: \.self) { ability in
                    Text("\(ability.shortValue.localizedUppercase)")
                        .fontWeight(.bold)
                        .foregroundStyle(.tint)
                        .frame(maxWidth: .infinity)
                }
            }

            GridRow {
                ForEach(Ability.allCases, id: \.self) { ability in
                    let abilityScore = creature.abilities[ability]
                    if let abilityScore, let abilityModifier = creature[ability] {
                        Text("\(abilityScore) (\(abilityModifier))")
                            .foregroundStyle(.tint)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("\(abilityScore, default: "—")")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
}

#Preview {
    let creature = Creature(
        name: "Adult Red Dragon",
        source: "MM",
        size: [.huge],
        type: [.dragon],
        abilities: [
            .strength: 27,
            .dexterity: 10,
            .constitution: 25,
            .intelligence: 16,
            .wisdom: 13,
            .charisma: 21,
        ],
        savingThrows: [
            .dexterity: 6,
            .constitution: 13,
            .wisdom: 7,
            .charisma: 11,
        ],
    )

    ScrollView {
        CreatureAbilitiesLegacy(creature: creature)
            .tint(.creatureTint)
            .padding()
    }
}
