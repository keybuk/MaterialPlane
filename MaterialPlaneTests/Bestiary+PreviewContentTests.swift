//
//  Bestiary+PreviewContentTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import Testing
@testable import MaterialPlane

struct BestiaryPreviewContentTests {
    @Test
    func `previews match the bestiary index`() {
        let index = Index(previewContentPath: "data/bestiary/index.json")
        #expect(Set(Bestiary.previews.keys) == Set(index.entries.keys))
    }

    @Test
    func `previews hold creatures from their source and their versions`() {
        for (source, bestiary) in Bestiary.previews {
            #expect(!bestiary.creatures.isEmpty, "\(source) has no creatures")
            #expect(bestiary.creatures.allSatisfy { $0.source == source || $0.versionOf?.source == source })
        }
    }

    @Test
    func `previews hold versions from another source`() throws {
        let bestiary = try #require(Bestiary.previews["MM"])
        let version = try #require(bestiary.creatures.first { $0.name == "Beholder (Variant Abilities)" })
        #expect(version.source == "VGM")
        #expect(version.versionOf == UID("Beholder", source: "MM"))
    }

    @Test
    func `previews resolve copies from another bestiary with templates`() throws {
        let bestiary = try #require(Bestiary.previews["$MP"])
        let copy = try #require(bestiary.creatures.first { $0.name == "Marty" })
        let parent = Creature.preview("Commoner", source: "MM")
        #expect(copy.hitPoints == parent.hitPoints)
        #expect(copy.languages != parent.languages)
    }
}
