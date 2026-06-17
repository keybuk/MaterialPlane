//
//  CreatureView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/3/26.
//

import FifthEdition
import SwiftUI

private struct Stat<Content: View>: View {
    let title: LocalizedStringKey
    let content: () -> Content

    init(_ title: LocalizedStringKey, @ContentBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(title)
                .fontWeight(.bold)
                .foregroundStyle(.tint)

            content()
        }
    }
}

struct CreatureView: View {
    let creature: Creature

    enum StatBlockStyle: String {
        case creature
        case modern
        case legacy
    }

    @AppStorage("statBlockStyle") private var statBlockStyle: CreatureView.StatBlockStyle = .creature

    var edition: Edition {
        switch statBlockStyle {
        case .creature:
            creature.edition
        case .modern:
            .modern
        case .legacy:
            .legacy
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(creature.name)")
                .font(edition == .modern ? .title.lowercaseSmallCaps() : .title)
                .fontDesign(edition == .modern ? .default : .serif)
                .fontWeight(edition == .modern ? .bold : .semibold)
                .foregroundStyle(.tint)

            if edition == .modern {
                Divider()
                    .background(.tint)
            }

            let sidekick = if let sidekick = creature.sidekick, sidekick.level != nil || !sidekick.isHidden {
                Text("\(sidekick, edition: edition); ")
            } else {
                Text("")
            }

            let alignment = if !creature.alignment.isEmpty {
                Text(", \(creature.alignment, edition: edition)")
            } else {
                Text("")
            }

            Text("\(sidekick)\(creature.size) \(creature.type, edition: edition)\(alignment)")
                .foregroundStyle(edition == .modern ? .secondary : .primary)
                .italic()

            if edition == .legacy {
                Divider()
                    .background(.tint)
            }

            HStack(alignment: .firstTextBaseline) {
                if !creature.armorClass.isEmpty {
                    Stat(edition == .modern ? "AC" : "Armor Class") {
                        Text("\(creature.armorClass)")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if edition == .modern, creature.initiative != nil,
                   let initiativeModifier = creature[.initiative],
                   let passiveInitiative = creature[passive: .initiative]
                {
                    Stat("Initiative") {
                        Text("\(initiativeModifier) (\(passiveInitiative))")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if let hitPoints = creature.hitPoints {
                Stat(edition == .modern ? "HP" : "Hit Points") {
                    Text("\(hitPoints)")
                }
            }

            // TODO: resources

            // TODO: speed
            Stat("Speed") {
                Text("TODO")
            }

            if edition == .modern {
                CreatureAbilities(creature: creature)
            } else if edition == .legacy {
                Divider()
                    .background(.tint)

                CreatureAbilitiesLegacy(creature: creature)

                Divider()
                    .background(.tint)
            }

            if edition == .legacy, !creature.savingThrows.isEmpty {
                // FIXME: MARKUP
                Stat("Saving Throws") {
                    Text("\(creature.savingThrows)")
                }
            } else if let savingThrowsSpecial = creature.savingThrows.special {
                // FIXME: MARKUP: actually Entry
                Stat("Saving Throws") {
                    Text("\(savingThrowsSpecial)")
                }
            }

            if !creature.skills.isEmpty {
                Stat("Skills") {
                    Text("\(creature.skills)")
                }
            }

            // TODO: tools

            if edition == .legacy, creature.initiative != nil,
               let initiativeModifier = creature[.initiative],
               let passiveInitiative = creature[passive: .initiative]
            {
                Stat("Initiative") {
                    Text("\(initiativeModifier) (\(passiveInitiative))")
                }
            }

            if !creature.damageVulnerabilities.isEmpty {
                Stat(edition == .modern ? "Vulnerabilities" : "Damage Vulnerabilities") {
                    Text("\(creature.damageVulnerabilities, edition: edition)")
                }
            }
            if !creature.damageResistances.isEmpty {
                Stat(edition == .modern ? "Resistances" : "Damage Resistances") {
                    Text("\(creature.damageResistances, edition: edition)")
                }
            }
            if edition == .modern, !creature.damageImmunities.isEmpty || !creature.conditionImmunities.isEmpty {
                Stat("Immunities") {
                    Text("\(creature.damageImmunities.union(creature.conditionImmunities), edition: edition)")
                }
            }
            if edition == .legacy, !creature.damageImmunities.isEmpty {
                Stat("Damage Immunities") {
                    Text("\(creature.damageImmunities, edition: edition)")
                }
            }
            if edition == .legacy, !creature.conditionImmunities.isEmpty {
                Stat("Condition Immunities") {
                    Text("\(creature.conditionImmunities, edition: edition)")
                }
            }

            // TODO: gear (not classic)

            let passivePerception = if let passive = creature[passive: .perception] {
                Text("\(!creature.senses.isEmpty ? ", " : "")\(edition == .modern ? "Passive Perception" : "passive Perception") \(passive)")
            } else {
                Text("")
            }

            Stat("Senses") {
                Text("\(creature.senses, edition: edition)\(passivePerception)")
            }

            if !creature.languages.isEmpty {
                // FIXME: ideally a type
                let languages = creature.languages
                    .sorted()
                    .map { AttributedString(edition == .modern ? $0.localizedCapitalized : $0) }

                Stat("Languages") {
                    Text("\(languages, format: .list(type: .and, width: .narrow))")
                }
            }

            if edition == .modern {
                Stat("CR") {
                    Text("\(creature.challenge)")
                }
            } else if edition == .legacy {
                HStack(alignment: .firstTextBaseline) {
                    Stat("Challenge") {
                        Text("\(creature.challenge)")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // Added in later books, and useful, so always display.
                    if let proficiencyBonus = creature.challenge.proficiencyBonus {
                        Stat("Proficiency Bonus") {
                            Text("\(proficiencyBonus)")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            // TODO: spell level
            // TODO: class level

            if edition == .legacy {
                Divider()
                    .background(.tint)
            }
        }
        .padding()
        .textSelection(.enabled)
        .tint(.creatureTint)
    }
}

#Preview("Dragon") {
    let creature = Creature(
        name: "Adult Red Dragon",
        source: "XMM",
        size: [.huge],
        type: CreatureType([.dragon],
                           tags: ["chromatic"]),
        alignment: [.chaoticEvil],
        armorClass: [19],
        hitPoints: "19d12 + 133",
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
        skills: [
            .perception: 13,
            .stealth: 6,
        ],
        initiative: Initiative.proficiency(.expertise),
        damageImmunities: [
            .damage(.fire),
        ],
        senses: [
            .sense(.blindsight, range: 60),
            .sense(.darkvision, range: 120),
        ],
        passivePerception: 23,
        languages: [
            "Common",
            "Draconic",
        ],
        challenge: Challenge(.cr(17),
                             experiencePointsLair: 20000) // FIXME: syntax
    )

    ScrollView {
        CreatureView(creature: creature)
    }
}

#Preview("Sidekick") {
    let creature = Creature(
        name: "Andir Valmakos",
        source: "DSotDQ",
        sidekick: Sidekick(
            level: 1,
            type: .spellcaster,
            tags: ["mage"],
            isHidden: false
        ),
        size: [.medium],
        type: CreatureType([.humanoid],
                           tags: ["human"]),
        alignment: [.chaoticGood],
        armorClass: [.ac(12, from: ["{@item leather armor|PHB}"])],
        hitPoints: "2d8 + 2",
        abilities: [
            .strength: 10,
            .dexterity: 12,
            .constitution: 12,
            .intelligence: 14,
            .wisdom: 11,
            .charisma: 10,
        ],
        savingThrows: [
            .wisdom: 2,
        ],
        skills: [
            .arcana: 4,
            .history: 4,
            .investigation: 4,
            .religion: 4,
        ],
        passivePerception: 10,
        languages: [
            "Common",
            "Draconic",
        ],
        challenge: Challenge(proficiencyBonus: .bonus(2)), // FIXME: syntax
    )

    ScrollView {
        CreatureView(creature: creature)
    }
}

#Preview("Classic") {
    let creature = Creature(
        name: "Adult Red Dragon",
        source: "MM",
        size: [.huge],
        type: [.dragon],
        alignment: [.chaoticEvil],
        armorClass: [.ac(19, from: ["natural armor"])],
        hitPoints: "19d12 + 133",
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
        skills: [
            .perception: 13,
            .stealth: 6,
        ],
        damageImmunities: [
            .damage(.fire),
        ],
        senses: [
            .sense(.blindsight, range: 60),
            .sense(.darkvision, range: 120),
        ],
        passivePerception: 23,
        languages: [
            "Common",
            "Draconic",
        ],
        challenge: Challenge(.cr(17)) // FIXME: syntax
    )

    ScrollView {
        CreatureView(creature: creature)
    }
}

#Preview("Specials") {
    let creature = Creature(
        name: "Nameless Thing",
        source: "TLotRR",
        size: [.huge, .gargantuan],
        type: [.monstrosity],
        armorClass: ["See Table 06"],
        hitPoints: "See {@table Table 06. Characteristics|TLotRR|Table 06}",
        abilities: [
            .strength: "See Table 06",
            .dexterity: "See Table 06",
            .constitution: "See Table 06",
            .intelligence: 1,
            .wisdom: 7,
            .charisma: 3,
        ],
        savingThrows: SavingThrows(
            [
                .dexterity: "your Wisdom modifier",
            ],
            special: "{@b Cha} normal + {@i [your Wisdom modifier]}"
        ),
        skills: [
            .stealth: "PB + dex",
        ],
        damageImmunities: [
            .damage(.lightning),
            .damage(.radiant),
            .conditional(
                [
                    .damage(.bludgeoning),
                    .damage(.piercing),
                    .damage(.slashing),
                ],
                note: "from nonmagical attacks that aren't silvered",
                isConditional: true
            ),
        ],
        conditionImmunities: [
            .condition(.charmed),
            .condition(.frightened),
        ],
        passivePerception: "your Wisdom modifier",
        challenge: Challenge(.special("See Table 06")) // FIXME: syntax
    )

    ScrollView {
        CreatureView(creature: creature)
    }
}
