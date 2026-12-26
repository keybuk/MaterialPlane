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
        Self(entity: .action, location: .shared(path: Actions.jsonPath), contents: \.actions)
    }
}

extension ContentFile where File == CharacterOptions, Content == CharacterOption {
    /// Options chosen when a character is created.
    static var characterOptions: Self {
        Self(entity: .characterOption, location: .shared(path: CharacterOptions.jsonPath), contents: \.characterOptions)
    }
}

extension ContentFile where File == ConditionsAndDiseases, Content == Condition.Rules {
    /// Rules for the conditions.
    static var conditions: Self {
        Self(entity: .condition, location: .shared(path: ConditionsAndDiseases.jsonPath), contents: \.conditions)
    }
}

extension ContentFile where File == CreatureTemplates, Content == CreatureTemplate {
    /// Templates that creatures apply.
    static var creatureTemplates: Self {
        Self(entity: .creatureTemplate, location: .shared(path: CreatureTemplates.jsonPath), contents: \.templates)
    }
}

extension ContentFile where File == ConditionsAndDiseases, Content == Disease.Rules {
    /// Rules for the diseases.
    static var diseases: Self {
        Self(entity: .disease, location: .shared(path: ConditionsAndDiseases.jsonPath), contents: \.diseases)
    }
}

extension ContentFile where File == TrapsAndHazards, Content == Hazard {
    /// Hazards.
    static var hazards: Self {
        Self(entity: .hazard, location: .shared(path: TrapsAndHazards.jsonPath), contents: \.hazards)
    }
}

extension ContentFile where File == Languages, Content == Language.Rules {
    /// Rules for the languages.
    static var languages: Self {
        Self(entity: .language, location: .shared(path: Languages.jsonPath), contents: \.languages)
    }
}

extension ContentFile where File == Objects, Content == Object {
    /// Objects.
    static var objects: Self {
        Self(entity: .object, location: .shared(path: Objects.jsonPath), contents: \.objects)
    }
}

extension ContentFile where File == OptionalFeatures, Content == OptionalFeature {
    /// Optional features, such as invocations and maneuvers.
    static var optionalFeatures: Self {
        Self(
            entity: .optionalFeature,
            location: .shared(path: OptionalFeatures.jsonPath),
            contents: \.optionalFeatures,
        )
    }
}

extension ContentFile where File == Rules, Content == Rule {
    /// Rules.
    static var rules: Self {
        Self(entity: .rule, location: .shared(path: Rules.jsonPath), contents: \.rules)
    }
}

extension ContentFile where File == Senses, Content == Sense.Rules {
    /// Rules for the senses.
    static var senses: Self {
        Self(entity: .sense, location: .shared(path: Senses.jsonPath), contents: \.senses)
    }
}

extension ContentFile where File == Skills, Content == Skill.Rules {
    /// Rules for the skills.
    static var skills: Self {
        Self(entity: .skill, location: .shared(path: Skills.jsonPath), contents: \.skills)
    }
}

extension ContentFile where File == Spells, Content == Spell {
    /// Spells.
    static var spells: Self {
        Self(
            entity: .spell,
            location: .indexed(indexPath: Spells.jsonIndexPath, basePath: Spells.jsonBasePath),
            contents: \.spells,
        )
    }
}

extension ContentFile where File == ConditionsAndDiseases, Content == Status.Rules {
    /// Rules for the statuses.
    static var statuses: Self {
        Self(entity: .status, location: .shared(path: ConditionsAndDiseases.jsonPath), contents: \.statuses)
    }
}

extension ContentFile where File == Tables, Content == Table {
    /// Tables.
    static var tables: Self {
        Self(entity: .table, location: .shared(path: Tables.jsonPath), contents: \.tables)
    }
}

extension ContentFile where File == TrapsAndHazards, Content == Trap {
    /// Traps.
    static var traps: Self {
        Self(entity: .trap, location: .shared(path: TrapsAndHazards.jsonPath), contents: \.traps)
    }
}
