//
//  PreviewContentTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import SwiftData
import Testing
@testable import MaterialPlane

struct PreviewContentTests {
    @Test
    func `bestiaries match the bestiary index`() {
        let index = PreviewContent.decode(Index.self, from: Bestiary.jsonIndexPath)
        #expect(Set(PreviewContent.bestiaries.keys) == Set(index.entries.keys))
    }

    @Test
    func `creatures come from every bestiary`() {
        for (source, bestiary) in PreviewContent.bestiaries {
            #expect(!bestiary.creature.isEmpty, "\(source) has no creatures")
            #expect(bestiary.creature.allSatisfy { $0.source == source })
        }

        let count = PreviewContent.bestiaries.values.reduce(0) { $0 + $1.creature.count }
        #expect(PreviewContent.creatures.count == count)
    }

    @Test
    func `creatures are sorted by name then source`() {
        for (a, b) in zip(PreviewContent.creatures, PreviewContent.creatures.dropFirst()) {
            #expect((a.name, a.source) <= (b.name, b.source))
        }
    }

    @Test(arguments: [
        ("Adult Red Dragon", "XMM", Edition.modern),
        ("Adult Red Dragon", "MM", Edition.legacy),
    ])
    func `creature looks up by name and source`(name: String, source: String, edition: Edition) {
        let creature = PreviewContent.creature(name, source: source)
        #expect(creature.name == name)
        #expect(creature.source == source)
        #expect(creature.edition == edition)
    }

    @Test
    @MainActor
    func `contentIndex trait imports every creature`() async throws {
        let modelContainer = try await PreviewContentIndex.makeSharedContext()

        let contentIndex = try #require(try modelContainer.mainContext
            .fetch(ContentIndex.fetchDescriptorForCurrent()).first)
        #expect(contentIndex.isImported)
        #expect(contentIndex.creatureIndexes.count == PreviewContent.creatures.count)
    }
}
