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
        let index = Index(previewContentPath: Bestiary.jsonIndexPath)
        #expect(Set(Bestiary.previews.keys) == Set(index.entries.keys))
    }

    @Test
    func `previews hold creatures from their source and their versions`() {
        for (source, bestiary) in Bestiary.previews {
            #expect(!bestiary.creature.isEmpty, "\(source) has no creatures")
            #expect(bestiary.creature.allSatisfy { $0.source == source || $0.versionOf?.source == source })
        }
    }

    @Test
    func `previews hold versions from another source`() throws {
        let bestiary = try #require(Bestiary.previews["MM"])
        let version = try #require(bestiary.creature.first { $0.name == "Beholder (Variant Abilities)" })
        #expect(version.source == "VGM")
        #expect(version.versionOf == UID("Beholder", source: "MM"))
    }

    @Test
    func `previews resolve copies from another bestiary with templates`() throws {
        let bestiary = try #require(Bestiary.previews["TftYP"])
        let copy = try #require(bestiary.creature.first { $0.name == "Ashdra" })
        let parent = Creature.preview("Commoner", source: "MM")
        #expect(copy.hitPoints == parent.hitPoints)
        #expect(copy.languages != parent.languages)
    }
}
