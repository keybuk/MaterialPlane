//
//  EntityIndex+FetchDescriptorTests.swift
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
struct EntityIndexFetchDescriptorTests {
    /// Returns a container holding a source with two creatures.
    /// - Parameters:
    ///   - isImported: Whether the source has been imported.
    ///   - format: Format the source was imported in.
    static func modelContainer(isImported: Bool, format: Int = SourceIndex.currentFormat) throws -> ModelContainer {
        let modelContainer = try ModelContainer(for: OriginIndex.self,
                                                SourceIndex.self,
                                                EntityIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceIndex = try SourceIndex(Source(
            name: "Monster Manifest (2025)",
            identifier: "XMF",
            kind: .book(.core),
        ))
        sourceIndex.isImported = isImported
        sourceIndex.format = format
        modelContainer.mainContext.insert(sourceIndex)
        for name in ["Goblin Bailiff Boss", "Goblin Bailiff"] {
            try sourceIndex.entityIndexes
                .append(EntityIndex(Creature.preview(name, source: "XMF"), entity: .creature))
        }
        try modelContainer.mainContext.save()

        return modelContainer
    }

    @Test
    func `fetchDescriptor(entity:) is the imported content of that kind by name`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext.fetch(EntityIndex.fetchDescriptor(entity: .creature))
        #expect(entityIndexes.map(\.name) == ["Goblin Bailiff", "Goblin Bailiff Boss"])
    }

    @Test
    func `fetchDescriptor(entity:) is empty for another kind`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext.fetch(EntityIndex.fetchDescriptor(entity: .spell))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:) is empty for a staged source`() throws {
        let modelContainer = try Self.modelContainer(isImported: false)

        let entityIndexes = try modelContainer.mainContext.fetch(EntityIndex.fetchDescriptor(entity: .creature))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:) is empty for a source in an older format`() throws {
        let modelContainer = try Self.modelContainer(isImported: true, format: SourceIndex.currentFormat - 1)

        let entityIndexes = try modelContainer.mainContext.fetch(EntityIndex.fetchDescriptor(entity: .creature))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:edition:searchText:) is the imported content of that edition by name`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, edition: .modern, searchText: ""))
        #expect(entityIndexes.map(\.name) == ["Goblin Bailiff", "Goblin Bailiff Boss"])
    }

    @Test
    func `fetchDescriptor(entity:edition:searchText:) is empty for another edition`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, edition: .legacy, searchText: ""))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:edition:searchText:) is the content whose name contains the text`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, edition: .modern, searchText: "boss"))
        #expect(entityIndexes.map(\.name) == ["Goblin Bailiff Boss"])
    }

    @Test
    func `fetchDescriptor(entity:edition:searchText:) is empty for a staged source`() throws {
        let modelContainer = try Self.modelContainer(isImported: false)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, edition: .modern, searchText: ""))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:source:searchText:) is the imported content of that source by name`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, source: "XMF", searchText: ""))
        #expect(entityIndexes.map(\.name) == ["Goblin Bailiff", "Goblin Bailiff Boss"])
    }

    @Test
    func `fetchDescriptor(entity:source:searchText:) is empty for another source`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, source: "MF", searchText: ""))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:source:searchText:) is the content whose name contains the text`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, source: "XMF", searchText: "boss"))
        #expect(entityIndexes.map(\.name) == ["Goblin Bailiff Boss"])
    }

    @Test
    func `fetchDescriptor(entity:source:searchText:) is empty for a staged source`() throws {
        let modelContainer = try Self.modelContainer(isImported: false)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, source: "XMF", searchText: ""))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:name:source:) is the content with that name and source`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, name: "Goblin Bailiff Boss", source: "XMF"))
        #expect(entityIndexes.map(\.name) == ["Goblin Bailiff Boss"])
    }

    @Test
    func `fetchDescriptor(entity:name:source:) is empty for another source`() throws {
        let modelContainer = try Self.modelContainer(isImported: true)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, name: "Goblin Bailiff Boss", source: "MF"))
        #expect(entityIndexes.isEmpty)
    }

    @Test
    func `fetchDescriptor(entity:name:source:) is empty for a staged source`() throws {
        let modelContainer = try Self.modelContainer(isImported: false)

        let entityIndexes = try modelContainer.mainContext
            .fetch(EntityIndex.fetchDescriptor(entity: .creature, name: "Goblin Bailiff Boss", source: "XMF"))
        #expect(entityIndexes.isEmpty)
    }
}
