//
//  Entity+CountTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct EntityCountTests {
    @Test(arguments: [
        (Entity.creature, "1 creature", "2 creatures"),
        (Entity.spell, "1 spell", "2 spells"),
        (Entity.item, "1 item", "2 items"),
        (Entity.class, "1 class", "2 classes"),
        (Entity.subclass, "1 subclass", "2 subclasses"),
        (Entity.species, "1 species", "2 species"),
        (Entity.background, "1 background", "2 backgrounds"),
        (Entity.feat, "1 feat", "2 feats"),
        (Entity.optionalFeature, "1 optional feature", "2 optional features"),
        (Entity.vehicle, "1 vehicle", "2 vehicles"),
        (Entity.object, "1 object", "2 objects"),
        (Entity.trap, "1 trap", "2 traps"),
        (Entity.hazard, "1 hazard", "2 hazards"),
        (Entity.deity, "1 deity", "2 deities"),
        (Entity.condition, "1 condition", "2 conditions"),
        (Entity.reward, "1 reward", "2 rewards"),
        (Entity.language, "1 language", "2 languages"),
        (Entity.recipe, "1 recipe", "2 recipes"),
        (Entity.deck, "1 deck", "2 decks"),
        (Entity.bastionFacility, "1 bastion facility", "2 bastion facilities"),
        (Entity.rule, "1 rule", "2 rules"),
        (Entity.table, "1 table", "2 tables"),
    ])
    func `counted(_:locale:) gives the number with a name that agrees with it`(
        entity: Entity,
        one: String,
        two: String,
    ) {
        #expect(entity.counted(1, locale: Locale(identifier: "en_US")) == one)
        #expect(entity.counted(2, locale: Locale(identifier: "en_US")) == two)
    }

    @Test(arguments: Entity.summarized)
    func `counted(_:locale:) names every kind a source is summarized by`(entity: Entity) {
        #expect(entity.counted(2, locale: Locale(identifier: "en_US")) != nil)
    }

    @Test
    func `counted(_:locale:) is nil for a kind that isn't summarized`() {
        #expect(Entity.classFeature.counted(2, locale: Locale(identifier: "en_US")) == nil)
    }

    @Test
    func `summarized lists each kind once`() {
        #expect(Set(Entity.summarized).count == Entity.summarized.count)
    }
}
