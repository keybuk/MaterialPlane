//
//  ContentIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/15/26.
//

import FifthEdition
import Foundation
import SwiftData
import Testing
@testable import MaterialPlane

@MainActor
struct ContentIndexActorTests {
    @Test
    func `fetchCurrentContent() with current content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        contentIndex.isImported = true
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchCurrentContent()
        #expect(await contentIndexActor.name == sourceRelease.name)
        #expect(await contentIndexActor.persistentModelID == contentIndex.id)
    }

    @Test
    func `fetchCurrentContent() with content in an older format`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        contentIndex.isImported = true
        contentIndex.format = ContentIndex.currentFormat - 1
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchCurrentContent()
        #expect(await contentIndexActor.name == nil)
    }

    @Test
    func `fetchCurrentContent() with only unimported content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchCurrentContent()
        #expect(await contentIndexActor.name == nil)
    }

    @Test
    func `fetchCurrentContent() with no content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchCurrentContent()
        #expect(await contentIndexActor.name == nil)
    }

    @Test
    func `fetchLatestUnimportedContent) with unimported content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchLatestUnimportedContent()
        #expect(await contentIndexActor.name == sourceRelease.name)
        #expect(await contentIndexActor.persistentModelID == contentIndex.id)
    }

    @Test
    func `fetchLatestUnimportedContent() with only imported content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        contentIndex.isImported = true
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchLatestUnimportedContent()
        #expect(await contentIndexActor.name == nil)
    }

    @Test
    func `fetchLatestUnimportedContent() with no content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchLatestUnimportedContent()
        #expect(await contentIndexActor.name == nil)
    }

    @Test
    func `fetchContentFor(sourceRelease:imageRelease:) returns new content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        #expect(await contentIndexActor.name == sourceRelease.name)

        #expect(try modelContainer.mainContext.fetchCount(ContentIndex.fetchDescriptorForAll()) == 1)
    }

    @Test
    func `fetchContentFor(sourceRelease:imageRelease:) returns existing content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        #expect(await contentIndexActor.name == sourceRelease.name)
        #expect(await contentIndexActor.persistentModelID == contentIndex.id)

        #expect(try modelContainer.mainContext.fetchCount(ContentIndex.fetchDescriptorForAll()) == 1)
    }

    @Test
    func `fetchContentFor(sourceRelease:imageRelease:) returns imported content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        contentIndex.isImported = true
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        #expect(await contentIndexActor.name == sourceRelease.name)
        #expect(await contentIndexActor.persistentModelID == contentIndex.id)

        #expect(try modelContainer.mainContext.fetchCount(ContentIndex.fetchDescriptorForAll()) == 1)
    }

    @Test
    func `fetchContentFor(sourceRelease:imageRelease:) returns new content for content in an older format`(
    ) async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        contentIndex.isImported = true
        contentIndex.format = ContentIndex.currentFormat - 1
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        #expect(await contentIndexActor.name == sourceRelease.name)
        #expect(await contentIndexActor.persistentModelID != contentIndex.id)

        #expect(try modelContainer.mainContext.fetchCount(ContentIndex.fetchDescriptorForAll()) == 2)
    }

    @Test
    func `isImportedInOlderFormat() with content in an older format`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        contentIndex.isImported = true
        contentIndex.format = ContentIndex.currentFormat - 1
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        #expect(try await contentIndexActor.isImportedInOlderFormat() == true)
    }

    @Test
    func `isImportedInOlderFormat() with imported content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                     imageRelease: imageRelease))
        contentIndex.isImported = true
        modelContainer.mainContext.insert(contentIndex)
        try modelContainer.mainContext.save()

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        #expect(try await contentIndexActor.isImportedInOlderFormat() == false)
    }

    @Test
    func `importCreature(:_)`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let creature = Creature(
            name: "Goblin Warrior",
            source: "TEST",
        )

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        #expect(await contentIndexActor.importCreature(creature) == true)
        try await contentIndexActor.importComplete(imported: true)

        let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
        #expect(contentIndexes.count == 1)
        #expect(contentIndexes[0].creatureIndexes.isEmpty == false)
        #expect(contentIndexes[0].creatureIndexes[0].creature == creature)
    }

    @Test
    func `importComplete(imported:) for successful import`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        try await contentIndexActor.importComplete(imported: true)

        // Record should have been saved, in the current format.
        let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
        #expect(contentIndexes.count == 1)
        #expect(contentIndexes[0].format == ContentIndex.currentFormat)

        // Should be returned by fetching current content, but not unimported content.
        let persistentModelID = await contentIndexActor.persistentModelID
        try await contentIndexActor.fetchCurrentContent()
        #expect(await contentIndexActor.persistentModelID == persistentModelID)
        #expect(await contentIndexActor.shouldImport == true)

        try await contentIndexActor.fetchLatestUnimportedContent()
        #expect(await contentIndexActor.persistentModelID == nil)
    }

    @Test
    func `importComplete(imported:) for declined import`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        let sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        let imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        try await contentIndexActor.importComplete(imported: false)

        // Record should have been saved.
        let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
        #expect(contentIndexes.count == 1)

        // Should not be returned by fetching current content, but by fetching unimported content and marked as not
        // to be imported.
        let persistentModelID = await contentIndexActor.persistentModelID
        try await contentIndexActor.fetchCurrentContent()
        #expect(await contentIndexActor.persistentModelID == nil)

        try await contentIndexActor.fetchLatestUnimportedContent()
        #expect(await contentIndexActor.persistentModelID == persistentModelID)
        #expect(await contentIndexActor.shouldImport == false)
    }

    @Test
    func `removeOldContent(all:) for all old content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        var sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        var imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let name = UUID().uuidString

        sourceRelease.name = name
        for idx in sourceRelease.assets.indices {
            let pathExtension = sourceRelease.assets[idx].browserDownloadURL.pathExtension
            sourceRelease.assets[idx].name = "src-\(name).\(pathExtension)"
        }
        imageRelease.name = name
        for idx in imageRelease.assets.indices {
            let pathExtension = imageRelease.assets[idx].browserDownloadURL.pathExtension
            imageRelease.assets[idx].name = "img-\(name).\(pathExtension)"
        }

        let importedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
        importedContentIndex.name = "v0.1"
        importedContentIndex.isImported = true
        importedContentIndex.shouldImport = true
        importedContentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
        modelContainer.mainContext.insert(importedContentIndex)

        let declinedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
        declinedContentIndex.name = "v0.2"
        declinedContentIndex.isImported = false
        declinedContentIndex.shouldImport = false
        importedContentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
        modelContainer.mainContext.insert(declinedContentIndex)

        let unimportedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                               imageRelease: imageRelease))
        unimportedContentIndex.name = "v0.2"
        importedContentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
        modelContainer.mainContext.insert(importedContentIndex)

        try modelContainer.mainContext.save()

        // Create a new latest release (v1), mark as imported.
        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        try await contentIndexActor.importComplete(imported: true)
        let persistentModelID = await contentIndexActor.persistentModelID

        try await contentIndexActor.removeOldContent(all: true)

        // Should have removed all but the latest imported.
        let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
        #expect(contentIndexes.count == 1)
        #expect(Set(contentIndexes.map(\.persistentModelID)) == [persistentModelID])
    }

    @Test
    func `removeOldContent(all:) for only unimported content`() async throws {
        let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                CreatureIndex.self,
                                                configurations: ModelConfiguration(isStoredInMemoryOnly: true))

        var sourceRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
        var imageRelease = try #require(await GitHubRelease
            .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

        let name = UUID().uuidString

        sourceRelease.name = name
        for idx in sourceRelease.assets.indices {
            let pathExtension = sourceRelease.assets[idx].browserDownloadURL.pathExtension
            sourceRelease.assets[idx].name = "src-\(name).\(pathExtension)"
        }
        imageRelease.name = name
        for idx in imageRelease.assets.indices {
            let pathExtension = imageRelease.assets[idx].browserDownloadURL.pathExtension
            imageRelease.assets[idx].name = "img-\(name).\(pathExtension)"
        }

        let importedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
        importedContentIndex.name = "v0.1"
        importedContentIndex.isImported = true
        importedContentIndex.shouldImport = true
        importedContentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
        modelContainer.mainContext.insert(importedContentIndex)

        let declinedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
        declinedContentIndex.name = "v0.2"
        declinedContentIndex.isImported = false
        declinedContentIndex.shouldImport = false
        importedContentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
        modelContainer.mainContext.insert(declinedContentIndex)

        let unimportedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                               imageRelease: imageRelease))
        unimportedContentIndex.name = "v0.2"
        importedContentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
        modelContainer.mainContext.insert(importedContentIndex)

        try modelContainer.mainContext.save()

        // Create a new latest release (v1), mark as declined.
        let contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease, imageRelease: imageRelease)
        try await contentIndexActor.importComplete(imported: true)
        let persistentModelID = await contentIndexActor.persistentModelID

        try await contentIndexActor.removeOldContent(all: false)

        // Shoud have removed the old declined and unimported, but left the new declined and old imported releases.
        let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
        #expect(contentIndexes.count == 2)
        #expect(Set(contentIndexes.map(\.persistentModelID)) == [
            importedContentIndex.persistentModelID,
            persistentModelID,
        ])
    }
}
