//
//  ContentFile+Entities.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition

extension ContentFile where File == Actions, Content == Action.Rules {
    /// Rules for the actions.
    static var actions: Self {
        Self(contents: \.actions)
    }
}

extension ContentFile where File == CharacterOptions, Content == CharacterOption {
    /// Options chosen when a character is created.
    static var characterOptions: Self {
        Self(contents: \.characterOptions)
    }
}

extension ContentFile where File == ConditionsAndDiseases, Content == Condition.Rules {
    /// Rules for the conditions.
    static var conditions: Self {
        Self(contents: \.conditions)
    }
}

extension ContentFile where File == CreatureTemplates, Content == CreatureTemplate {
    /// Templates that creatures apply.
    static var creatureTemplates: Self {
        Self(contents: \.templates)
    }
}

extension ContentFile where File == ConditionsAndDiseases, Content == Disease.Rules {
    /// Rules for the diseases.
    static var diseases: Self {
        Self(contents: \.diseases)
    }
}

extension ContentFile where File == TrapsAndHazards, Content == Hazard {
    /// Hazards.
    static var hazards: Self {
        Self(contents: \.hazards)
    }
}

extension ContentFile where File == Languages, Content == Language.Rules {
    /// Rules for the languages.
    static var languages: Self {
        Self(contents: \.languages)
    }
}

extension ContentFile where File == Objects, Content == Object {
    /// Objects.
    static var objects: Self {
        Self(contents: \.objects)
    }
}

extension ContentFile where File == OptionalFeatures, Content == OptionalFeature {
    /// Optional features, such as invocations and maneuvers.
    static var optionalFeatures: Self {
        Self(contents: \.optionalFeatures)
    }
}

extension ContentFile where File == Rules, Content == Rule {
    /// Rules.
    static var rules: Self {
        Self(contents: \.rules)
    }
}

extension ContentFile where File == Senses, Content == Sense.Rules {
    /// Rules for the senses.
    static var senses: Self {
        Self(contents: \.senses)
    }
}

extension ContentFile where File == Skills, Content == Skill.Rules {
    /// Rules for the skills.
    static var skills: Self {
        Self(contents: \.skills)
    }
}

extension ContentFile where File == Spells, Content == Spell {
    /// Spells.
    static var spells: Self {
        Self(contents: \.spells)
    }
}

extension ContentFile where File == ConditionsAndDiseases, Content == Status.Rules {
    /// Rules for the statuses.
    static var statuses: Self {
        Self(contents: \.statuses)
    }
}

extension ContentFile where File == Tables, Content == Table {
    /// Tables.
    static var tables: Self {
        Self(contents: \.tables)
    }
}

extension ContentFile where File == TrapsAndHazards, Content == Trap {
    /// Traps.
    static var traps: Self {
        Self(contents: \.traps)
    }
}
