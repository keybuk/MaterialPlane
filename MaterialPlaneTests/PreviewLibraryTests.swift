//
//  PreviewLibraryTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import SwiftData
import Testing
@testable import MaterialPlane

@MainActor
struct PreviewLibraryTests {
    @Test
    func `shared context imports every preview creature`() async throws {
        let modelContainer = try await PreviewLibrary.makeSharedContext()

        let entityIndexes = try modelContainer.mainContext.fetch(EntityIndex.fetchDescriptor(entity: .creature))
        #expect(entityIndexes.count == Creature.previews.count)
    }

    @Test
    func `shared context imports every preview spell`() async throws {
        let modelContainer = try await PreviewLibrary.makeSharedContext()

        let entityIndexes = try modelContainer.mainContext.fetch(EntityIndex.fetchDescriptor(entity: .spell))
        #expect(entityIndexes.count == Spell.previews.count)
    }

    @Test
    func `shared context imports a source for each bestiary and file of spells`() async throws {
        let modelContainer = try await PreviewLibrary.makeSharedContext()

        let sourceIndexes = try modelContainer.mainContext.fetch(SourceIndex.fetchDescriptorForImported())
        let sources = Set(Creature.previews.map(\.source)).union(Spell.previews.map(\.source))
        #expect(Set(sourceIndexes.map(\.identifier)) == sources)
    }
}
