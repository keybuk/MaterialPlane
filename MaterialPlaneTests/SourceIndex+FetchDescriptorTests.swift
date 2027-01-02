//
//  SourceIndex+FetchDescriptorTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData
import Testing
@testable import MaterialPlane

@MainActor
struct SourceIndexFetchDescriptorTests {
    /// Returns a container holding an imported XMF and MF, and a staged XMF and XTH.
    static func modelContainer() throws -> ModelContainer {
        let modelContainer = try ModelContainer(for: OriginIndex.self,
                                                SourceIndex.self,
                                                EntityIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let imported = try [
            SourceIndex(Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core)), version: "1"),
            SourceIndex(Source(name: "Monster Manifest (2014)", identifier: "MF", kind: .book(.core)), version: "1"),
        ]
        let staged = try [
            SourceIndex(Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core)), version: "2"),
            SourceIndex(Source(name: "Tenant's Handbook (2024)", identifier: "XTH", kind: .book(.core))),
        ]
        for sourceIndex in imported {
            sourceIndex.isImported = true
        }
        for sourceIndex in imported + staged {
            modelContainer.mainContext.insert(sourceIndex)
        }
        try modelContainer.mainContext.save()

        return modelContainer
    }

    @Test
    func `fetchDescriptorForImported() is the imported sources by name`() throws {
        let modelContainer = try Self.modelContainer()

        let sourceIndexes = try modelContainer.mainContext.fetch(SourceIndex.fetchDescriptorForImported())
        #expect(sourceIndexes.map(\.identifier) == ["MF", "XMF"])
        #expect(sourceIndexes.map(\.version) == ["1", "1"])
    }

    @Test
    func `fetchDescriptorForImported(identifier:) is the imported source and not the staged one`() throws {
        let modelContainer = try Self.modelContainer()

        let sourceIndexes = try modelContainer.mainContext
            .fetch(SourceIndex.fetchDescriptorForImported(identifier: "XMF"))
        #expect(sourceIndexes.map(\.version) == ["1"])
    }

    @Test
    func `fetchDescriptorForImported(identifier:) is empty for a source only staged`() throws {
        let modelContainer = try Self.modelContainer()

        let sourceIndexes = try modelContainer.mainContext
            .fetch(SourceIndex.fetchDescriptorForImported(identifier: "XTH"))
        #expect(sourceIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptorForStaged() is the sources not yet imported`() throws {
        let modelContainer = try Self.modelContainer()

        let sourceIndexes = try modelContainer.mainContext.fetch(SourceIndex.fetchDescriptorForStaged())
        #expect(Set(sourceIndexes.map(\.identifier)) == ["XMF", "XTH"])
    }
}
