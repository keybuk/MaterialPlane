//
//  EntityIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct EntityIndexTests {
    @Test
    func `init copies the keys of the content`() throws {
        let creature = Creature.preview("Goblin Warrior", source: "XMM")

        let entityIndex = try EntityIndex(creature, entity: .creature)
        #expect(entityIndex.entity == .creature)
        #expect(entityIndex.name == "Goblin Warrior")
        #expect(entityIndex.source == "XMM")
        #expect(entityIndex.edition == creature.edition)
    }

    @Test
    func `content(as:) is the content it was created for`() throws {
        let creature = Creature.preview("Goblin Warrior", source: "XMM")

        let entityIndex = try EntityIndex(creature, entity: .creature)
        #expect(try entityIndex.content(as: Creature.self) == creature)
    }

    @Test
    func `content(as:) throws for content of another type`() throws {
        let creature = Creature.preview("Goblin Warrior", source: "XMM")

        let entityIndex = try EntityIndex(creature, entity: .creature)
        #expect(throws: DecodingError.self) {
            try entityIndex.content(as: [String].self)
        }
    }
}
