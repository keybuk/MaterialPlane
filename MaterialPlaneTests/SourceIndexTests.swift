//
//  SourceIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData
import Testing
@testable import MaterialPlane

struct SourceIndexTests {
    static let source = Source(
        name: "Monster Manifest (2025)",
        identifier: "XMF",
        kind: .book(.core),
        published: Date(timeIntervalSinceReferenceDate: 0),
        counts: [.creature: 503],
    )

    @Test
    func `init copies the keys of the source and is staged in the current format`() throws {
        let sourceIndex = try SourceIndex(Self.source, version: "2.42.0", isRequired: true, requirements: ["XTH"])

        #expect(sourceIndex.identifier == "XMF")
        #expect(sourceIndex.name == "Monster Manifest (2025)")
        #expect(sourceIndex.published == Self.source.published)
        #expect(sourceIndex.version == "2.42.0")
        #expect(sourceIndex.format == SourceIndex.currentFormat)
        #expect(!sourceIndex.isImported)
        #expect(sourceIndex.isRequired)
        #expect(sourceIndex.requirements == ["XTH"])
    }

    @Test
    func `source is the source it was created for`() throws {
        let sourceIndex = try SourceIndex(Self.source)
        #expect(try sourceIndex.source == Self.source)
    }

    @Test
    func `artworkPaths are kept by the store`() throws {
        let modelContainer = try LibrarianTests.modelContainer()
        let sourceIndex = try SourceIndex(Self.source)
        #expect(sourceIndex.artworkPaths.isEmpty)

        sourceIndex.artworkPaths = ["covers/XMF.webp", "bestiary/tokens/XMF/Goblin Bailiff.webp"]
        let modelContext = ModelContext(modelContainer)
        modelContext.insert(sourceIndex)
        try modelContext.save()

        let stored = try #require(try ModelContext(modelContainer).fetch(FetchDescriptor<SourceIndex>()).first)
        #expect(stored.artworkPaths == ["bestiary/tokens/XMF/Goblin Bailiff.webp", "covers/XMF.webp"])
    }

    @Test
    func `skippedEntities are kept as their raw values`() throws {
        let sourceIndex = try SourceIndex(Self.source)
        #expect(sourceIndex.skippedEntities.isEmpty)

        sourceIndex.skippedEntities = [.spell, .item]
        #expect(sourceIndex.skippedEntityRawValues == ["item", "spell"])
        #expect(sourceIndex.skippedEntities == [.item, .spell])
    }
}
