//
//  StringInterpolation+FifthEdition.swift
//  FifthEdition
//
//  Created by Scott James Remnant on 6/14/26.
//

import FifthEdition
import SwiftUI

extension LocalizedStringKey.StringInterpolation {
    // MARK: -

    // MARK: Ability

    mutating func appendInterpolation(_ ability: Ability, width: Ability.Width = .standard) {
        appendInterpolation(ability.attributedString(width: width))
    }

    mutating func appendInterpolation(_ abilityModifier: AbilityModifier) {
        appendInterpolation(abilityModifier.attributedString())
    }

    mutating func appendInterpolation(_ abilityScore: AbilityScore) {
        appendInterpolation(abilityScore.attributedString())
    }

    mutating func appendInterpolation(_ passive: Passive) {
        appendInterpolation(passive.attributedString())
    }

    mutating func appendInterpolation(_ savingThrows: SavingThrows) {
        appendInterpolation(savingThrows.attributedString())
    }

    mutating func appendInterpolation(_ skill: Skill) {
        appendInterpolation(skill.attributedString())
    }

    mutating func appendInterpolation(_ skills: Skills) {
        appendInterpolation(skills.attributedString())
    }

    // MARK: Alignment

    mutating func appendInterpolation(_ alignment: FifthEdition.Alignment, edition: Edition = .modern) {
        appendInterpolation(alignment.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ alignmentOption: AlignmentOption, edition: Edition = .modern) {
        appendInterpolation(alignmentOption.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ creatureAlignment: CreatureAlignment, edition: Edition = .modern) {
        appendInterpolation(creatureAlignment.attributedString(edition: edition))
    }

    // MARK: Challenge

    mutating func appendInterpolation(_ armorClass: ArmorClass) {
        appendInterpolation(armorClass.attributedString())
    }

    mutating func appendInterpolation(_ armorClass: [ArmorClass]) {
        appendInterpolation(armorClass.attributedString())
    }

    mutating func appendInterpolation(_ challenge: Challenge, edition: Edition = .modern,) {
        appendInterpolation(challenge.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ challengeRating: ChallengeRating) {
        appendInterpolation(challengeRating.attributedString())
    }

    mutating func appendInterpolation(_ hitPoints: HitPoints) {
        appendInterpolation(hitPoints.attributedString())
    }

    mutating func appendInterpolation(_ proficiencyBonus: ProficiencyBonus) {
        appendInterpolation(proficiencyBonus.attributedString())
    }

    // MARK: Environment

    mutating func appendInterpolation(_ condition: Condition, edition: Edition = .modern) {
        appendInterpolation(condition.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ conditional: Conditional, edition: Edition = .modern) {
        appendInterpolation(conditional.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ conditionals: Set<Conditional>, edition: Edition = .modern) {
        appendInterpolation(conditionals.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ creatureSense: CreatureSense, edition: Edition = .modern) {
        appendInterpolation(creatureSense.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ creatureSenses: Set<CreatureSense>, edition: Edition = .modern) {
        appendInterpolation(creatureSenses.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ damage: Damage, edition: Edition = .modern) {
        appendInterpolation(damage.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ sense: Sense, edition: Edition = .modern) {
        appendInterpolation(sense.attributedString(edition: edition))
    }

    // MARK: Size

    mutating func appendInterpolation(_ creatureSize: CreatureSize) {
        appendInterpolation(creatureSize.attributedString())
    }

    mutating func appendInterpolation(_ size: Size) {
        appendInterpolation(size.attributedString())
    }

    // MARK: Type

    mutating func appendInterpolation(_ creatureType: CreatureType, edition: Edition = .modern) {
        appendInterpolation(creatureType.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ sidekick: Sidekick, edition: Edition = .modern) {
        appendInterpolation(sidekick.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ sidekickType: SidekickType, edition: Edition = .modern) {
        appendInterpolation(sidekickType.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ type: Type, style: Type.Style = .normal, edition: Edition = .modern) {
        appendInterpolation(type.attributedString(style: style, edition: edition))
    }

    // MARK: -

    // MARK: Tag

    mutating func appendInterpolation(_ tag: Tag, edition: Edition = .modern) {
        appendInterpolation(tag.attributedString(edition: edition))
    }

    mutating func appendInterpolation(_ tags: Set<Tag>, edition: Edition = .modern) {
        appendInterpolation(tags.attributedString(edition: edition))
    }

    // MARK: -

    // MARK: DiceNotation

    mutating func appendInterpolation(_ die: Die) {
        appendInterpolation(die.attributedString())
    }

    mutating func appendInterpolation(_ dice: Dice) {
        appendInterpolation(dice.attributedString())
    }

    mutating func appendInterpolation(_ diceNotation: DiceNotation) {
        appendInterpolation(diceNotation.attributedString())
    }
}
