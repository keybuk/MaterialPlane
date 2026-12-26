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

extension CopyingContentFile where File == LegendaryGroups, Content == LegendaryGroup {
    /// Groups of legendary creatures, with their lair actions and regional effects.
    static var legendaryGroups: Self {
        Self(contents: \.legendaryGroups)
    }
}
