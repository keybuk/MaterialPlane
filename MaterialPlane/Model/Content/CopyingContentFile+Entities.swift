//
//  CopyingContentFile+Entities.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition

extension CopyingContentFile where File == Backgrounds, Content == Background {
    /// Backgrounds.
    static var backgrounds: Self {
        Self(contents: \.backgrounds)
    }
}

extension CopyingContentFile where File == Bestiary, Content == Creature {
    /// Creatures, which may also apply the templates of ``ContentFile/creatureTemplates``.
    static var creatures: Self {
        Self(contents: \.creatures)
    }
}

extension CopyingContentFile where File == Feats, Content == Feat {
    /// Feats.
    static var feats: Self {
        Self(contents: \.feats)
    }
}

extension CopyingContentFile where File == Items, Content == Item {
    /// Groups of items, such as the arcane focuses.
    static var itemGroups: Self {
        Self(contents: \.groups)
    }
}

extension CopyingContentFile where File == Items, Content == Item {
    /// Items.
    static var items: Self {
        Self(contents: \.items)
    }
}

extension CopyingContentFile where File == LegendaryGroups, Content == LegendaryGroup {
    /// Groups of legendary creatures, with their lair actions and regional effects.
    static var legendaryGroups: Self {
        Self(contents: \.legendaryGroups)
    }
}

extension CopyingContentFile where File == MagicVariants, Content == MagicVariant {
    /// Magic variants of items, such as a +1 weapon.
    static var magicVariants: Self {
        Self(contents: \.variants)
    }
}

extension CopyingContentFile where File == Taxonomy, Content == Species {
    /// Species.
    static var species: Self {
        Self(contents: \.species)
    }
}

extension CopyingContentFile where File == Spells, Content == Spell {
    /// Spells.
    static var spells: Self {
        Self(contents: \.spells)
    }
}

extension CopyingContentFile where File == Taxonomy, Content == Subspecies {
    /// Subspecies.
    static var subspecies: Self {
        Self(contents: \.subspecies)
    }
}
