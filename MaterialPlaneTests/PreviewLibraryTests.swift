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
    func `shared context imports a source for each bestiary`() async throws {
        let modelContainer = try await PreviewLibrary.makeSharedContext()

        let sourceIndexes = try modelContainer.mainContext.fetch(SourceIndex.fetchDescriptorForImported())
        #expect(Set(sourceIndexes.map(\.identifier)) == Set(Creature.previews.map(\.source)))
    }
}
