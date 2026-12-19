//
//  PreviewContentIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/18/26.
//

import FifthEdition
import SwiftData
import Testing
@testable import MaterialPlane

@MainActor
struct PreviewContentIndexTests {
    @Test
    func `shared context imports every preview creature`() async throws {
        let modelContainer = try await PreviewContentIndex.makeSharedContext()

        let contentIndex = try #require(try modelContainer.mainContext
            .fetch(ContentIndex.fetchDescriptorForCurrent()).first)
        #expect(contentIndex.isImported)
        #expect(contentIndex.creatureIndexes.count == Creature.previews.count)
    }
}
