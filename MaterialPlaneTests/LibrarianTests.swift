//
//  LibrarianTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData
import Testing
@testable import MaterialPlane

struct LibrarianTests {
    static let origin = Origin.site(URL(filePath: "/5etools"))
    static let mf = Source(name: "Monster Manifest (2014)", identifier: "MF", kind: .book(.core))
    static let xmf = Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core))

    /// Returns an empty store in memory.
    static func modelContainer() throws -> ModelContainer {
        try ModelContainer(for: OriginIndex.self,
                           SourceIndex.self,
                           EntityIndex.self,
                           MapIndex.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    /// Returns a curator that keeps no artwork, for the tests that remove sources that have none.
    private static func curator() -> Curator {
        Curator(directory: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
    }

    /// Writes the indexes of a catalog to a new folder.
    /// - Parameters:
    ///   - version: Version of the catalog.
    ///   - identifier: Identifier of the one book that the catalog offers.
    /// - Returns: URL of the folder, for the test to remove.
    /// - Throws: An error if the folder can't be written.
    private func catalogFolder(version: String, offering identifier: String) throws -> URL {
        let indexes = [
            "data/adventures.json": #"{"adventure": []}"#,
            "data/books.json": """
            {"book": [
                {"name": "A Book", "id": "\(identifier)", "source": "\(identifier)", "group": "core",
                 "published": "2025-02-18", "contents": []}
            ]}
            """,
            "data/changelog.json": #"[{"ver": "\#(version)", "date": "2026-12-05", "txt": "- Added content"}]"#,
            "search/index.json": #"{"x": [], "m": {"s": {}}}"#,
        ]

        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        for (path, json) in indexes {
            let fileURL = folderURL.appending(path: path, directoryHint: .notDirectory)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
            )
            try Data(json.utf8).write(to: fileURL)
        }

        return folderURL
    }

    /// Imports the Monster Manifest from the origin of the suite at version 2.42.0.
    /// - Parameter librarian: Librarian of the store to import it into.
    /// - Returns: Identifier of the index of the origin.
    /// - Throws: An error if the store can't be saved.
    private func importXMF(with librarian: Librarian) async throws -> PersistentIdentifier {
        let originID = try await librarian.index(of: Self.origin.with(version: "2.42.0"))
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: "2.42.0",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([sourceID])
        return originID
    }

    @Test
    func `detached(modelContainer:) creates a librarian of the store`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = await Librarian.detached(modelContainer: modelContainer)

        _ = try await librarian.index(of: Self.origin)

        let originIndexes = try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>())
        #expect(originIndexes.count == 1)
    }

    @Test
    func `index(of:) adds an origin once`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        #expect(try await librarian.index(of: Self.origin) == originID)

        let otherID = try await librarian.index(of: .site(URL(filePath: "/other")))
        #expect(otherID != originID)

        let originIndexes = try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>())
        #expect(originIndexes.count == 2)
    }

    @Test
    func `record(_:for:at:) keeps the release of a repository that a check found`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        let repository = GitHubRepository(owner: "octocat", name: "Hello-World")
        let images = GitHubRepository(owner: "octocat", name: "Hello-Images")
        let origin = Origin.repository(repository, images: images, tag: "v2.42.0", version: "2.42.0")
        let update = Origin.repository(repository, images: images, tag: "v2.43.0", version: "2.43.0")
        let originID = try await librarian.index(of: origin)
        let sourceID = try await librarian.stage(
            Self.mf,
            version: "2.42.0",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([sourceID])

        let date = Date(timeIntervalSinceReferenceDate: 820_000_000)
        try await librarian.record(update, for: originID, at: date)

        let modelContext = ModelContext(modelContainer)
        let originIndex = try #require(try modelContext.fetch(FetchDescriptor<OriginIndex>()).first)
        #expect(try originIndex.origin == origin)
        #expect(originIndex.checkedAt == date)
        #expect(try originIndex.update == update)

        // A later check that finds the origin as it is clears the one found before.
        try await librarian.record(nil, for: originID, at: date)
        let laterIndex = try #require(try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>()).first)
        #expect(try laterIndex.origin == origin)
        #expect(try laterIndex.update == nil)
    }

    @Test
    func `record(_:for:at:) moves a site to the version a check found, with its sources`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        let originID = try await librarian.index(of: Self.origin.with(version: "2.42.0"))
        let sourceID = try await librarian.stage(
            Self.mf,
            version: "2.42.0",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([sourceID])

        try await librarian.record(Self.origin.with(version: "2.43.0"), for: originID)

        let originIndex = try #require(try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>()).first)
        #expect(try originIndex.origin == Self.origin.with(version: "2.43.0"))
        #expect(try originIndex.update == nil)
        #expect(originIndex.sourceIndexes.map(\.version) == ["2.42.0"])
    }

    @Test
    func `record(_:for:at:) moves a repository with no sources to the release a check found`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        let repository = GitHubRepository(owner: "octocat", name: "Hello-World")
        let images = GitHubRepository(owner: "octocat", name: "Hello-Images")
        let update = Origin.repository(repository, images: images, tag: "v2.43.0", version: "2.43.0")
        let originID = try await librarian.index(of: .repository(repository, images: images, tag: "v2.42.0"))

        try await librarian.record(update, for: originID)
        #expect(try await librarian.index(of: update) == originID)

        let originIndex = try #require(try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>()).first)
        #expect(try originIndex.origin == update)
        #expect(try originIndex.update == nil)
    }

    @Test
    func `checkOrigins(ignoringInterval:at:cache:urlSession:) records the version of each catalog`() async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let fileURL = folderURL.appending(path: Changelog.jsonPath, directoryHint: .notDirectory)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        defer { try? FileManager.default.removeItem(at: folderURL) }
        try Data(#"[{"ver": "2.43.0", "date": "2026-12-05", "txt": "- Added content"}]"#.utf8).write(to: fileURL)

        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        _ = try await librarian.index(of: .folder(folderURL))

        let date = Date(timeIntervalSinceReferenceDate: 820_000_000)
        let errors = try await librarian.checkOrigins(ignoringInterval: false, at: date)
        #expect(errors.isEmpty)

        let originIndex = try #require(try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>()).first)
        #expect(originIndex.version == "2.43.0")
        #expect(originIndex.checkedAt == date)
    }

    @Test
    func `checkOrigins(ignoringInterval:at:cache:urlSession:) returns the error of a catalog`() async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        _ = try await librarian.index(of: .folder(folderURL))

        // The folder has no changelog, so it can't be checked.
        let errors = try await librarian.checkOrigins(ignoringInterval: false)
        #expect(errors.keys.sorted() == [Origin.folder(folderURL).name])
        #expect(errors.values.first is ContentLoaderError)

        let originIndex = try #require(try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>()).first)
        #expect(originIndex.checkedAt == nil)
    }

    @Test
    func `checkOrigins(ignoringInterval:at:cache:urlSession:) leaves a repository checked lately`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        let repository = GitHubRepository(owner: "octocat", name: UUID().uuidString)
        let origin = Origin.repository(repository, images: repository, tag: "v2.42.0")
        let originID = try await librarian.index(of: origin)

        let date = Date(timeIntervalSinceReferenceDate: 820_000_000)
        try await librarian.record(nil, for: originID, at: date)

        // Nothing answers for the repository, so a check of it would be an error.
        let urlSession = StubURLProtocol.urlSession()
        let cache = Cache(
            directory: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory),
            urlSession: urlSession,
        )
        let errors = try await librarian.checkOrigins(
            ignoringInterval: false,
            at: date.addingTimeInterval(60),
            cache: cache,
            urlSession: urlSession,
        )
        #expect(errors.isEmpty)

        let laterErrors = try await librarian.checkOrigins(
            ignoringInterval: true,
            at: date.addingTimeInterval(60),
            cache: cache,
            urlSession: urlSession,
        )
        #expect(laterErrors.count == 1)
    }

    @Test
    func `catalogsWithUpdates(cache:) names a catalog that a check found at a newer version`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())
        let originID = try await importXMF(with: librarian)
        #expect(try await librarian.catalogsWithUpdates().isEmpty)

        try await librarian.record(Self.origin.with(version: "2.43.0"), for: originID)
        #expect(try await librarian.catalogsWithUpdates() == [Self.origin.name])
    }

    @Test
    func `catalogsWithUpdates(cache:) names another catalog of a later version that offers the source`() async throws {
        let folderURL = try catalogFolder(version: "2.42.1", offering: "XMF")
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let librarian = try Librarian(modelContainer: Self.modelContainer())
        _ = try await importXMF(with: librarian)
        let otherID = try await librarian.index(of: .folder(folderURL))
        try await librarian.record(.folder(folderURL, version: "2.42.0"), for: otherID)
        #expect(try await librarian.catalogsWithUpdates().isEmpty)

        try await librarian.record(.folder(folderURL, version: "2.42.1"), for: otherID)
        #expect(try await librarian.catalogsWithUpdates() == [Origin.folder(folderURL).name])
    }

    @Test
    func `catalogsWithUpdates(cache:) leaves out a later catalog that doesn't offer the source`() async throws {
        let folderURL = try catalogFolder(version: "2.42.1", offering: "XTH")
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let librarian = try Librarian(modelContainer: Self.modelContainer())
        _ = try await importXMF(with: librarian)
        let otherID = try await librarian.index(of: .folder(folderURL))
        try await librarian.record(.folder(folderURL, version: "2.42.1"), for: otherID)
        #expect(try await librarian.catalogsWithUpdates().isEmpty)
    }

    @Test
    func `updateOrigin(_:) moves a catalog to the origin it can be updated to, with its sources`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        let repository = GitHubRepository(owner: "octocat", name: "Hello-World")
        let images = GitHubRepository(owner: "octocat", name: "Hello-Images")
        let origin = Origin.repository(repository, images: images, tag: "v2.42.0", version: "2.42.0")
        let update = Origin.repository(repository, images: images, tag: "v2.43.0", version: "2.43.0")
        let originID = try await librarian.index(of: origin)
        let sourceID = try await librarian.stage(
            Self.mf,
            version: "2.42.0",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([sourceID])
        try await librarian.record(update, for: originID)

        try await librarian.updateOrigin(origin)
        #expect(try await librarian.index(of: update) == originID)

        let originIndex = try #require(try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>()).first)
        #expect(try originIndex.origin == update)
        #expect(try originIndex.update == nil)
        #expect(originIndex.sourceIndexes.map(\.version) == ["2.42.0"])
    }

    @Test
    func `updateOrigin(_:) leaves a catalog that has nothing to be updated to`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)
        let originID = try await librarian.index(of: Self.origin)

        try await librarian.updateOrigin(Self.origin)
        #expect(try await librarian.index(of: Self.origin) == originID)
    }

    @Test
    func `index(of:) keeps a folder with its bookmark, and adds it once`() async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: .folder(folderURL))

        let originIndexes = try ModelContext(modelContainer).fetch(FetchDescriptor<OriginIndex>())
        let originIndex = try #require(originIndexes.first)
        #expect(originIndexes.count == 1)
        #expect(originIndex.bookmarkData != nil)
        #expect(try originIndex.origin.localURL?.filePath == folderURL.filePath)
        #expect(try originIndex.accessibleOrigin == originIndex.origin)

        #expect(try await librarian.index(of: .folder(folderURL)) == originID)
        #expect(try await librarian.index(of: originIndex.accessibleOrigin) == originID)
    }

    @Test
    func `stage(_:version:isRequired:requirements:from:) stages a source of the origin`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        _ = try await librarian.stage(
            Self.xmf,
            version: "2.42.0",
            isRequired: false,
            requirements: ["XTH"],
            from: originID,
        )

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)

        let sourceIndex = try #require(modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).first)
        #expect(sourceIndex.identifier == "XMF")
        #expect(sourceIndex.version == "2.42.0")
        #expect(sourceIndex.requirements == ["XTH"])
        #expect(try sourceIndex.originIndex?.origin == Self.origin)
    }

    @Test
    func `commit(_:) imports staged sources with their content`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(
            [Creature.preview("Goblin Bailiff Boss", source: "XMF"), Creature.preview("Goblin Bailiff", source: "XMF")],
            entity: .creature,
            for: sourceID,
        )
        try await librarian.stage(artworkAt: ["covers/XMF.webp"], for: sourceID)
        try await librarian.skip([.spell], for: sourceID)

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .creature)).isEmpty)

        try await librarian.commit([sourceID])

        let entityIndexes = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .creature))
        #expect(entityIndexes.map(\.name) == ["Goblin Bailiff", "Goblin Bailiff Boss"])

        let sourceIndex = try #require(modelContext.fetch(SourceIndex.fetchDescriptorForImported()).first)
        #expect(sourceIndex.artworkPaths == ["covers/XMF.webp"])
        #expect(sourceIndex.skippedEntities == [.spell])
    }

    @Test
    func `commit(_:) imports the book of a staged source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([EntityIndexTests.book()], entity: .book, for: sourceID)
        try await librarian.commit([sourceID])

        let modelContext = ModelContext(modelContainer)
        let entityIndexes = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .book))
        #expect(entityIndexes.map(\.name) == ["Monster Manifest (2025)"])
        #expect(entityIndexes.first?.sourceIndex?.identifier == "XMF")
    }

    @Test
    func `commit(_:) imports the maps of a staged source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([MapIndexTests.map, MapIndexTests.playerMap], chapter: 2, of: "XMF", for: sourceID)
        try await librarian.commit([sourceID])

        let mapIndexes = try ModelContext(modelContainer).fetch(FetchDescriptor<MapIndex>(sortBy: [.init(\.title)]))
        #expect(mapIndexes.map(\.identifier) == ["00a", nil])
        #expect(mapIndexes.map(\.chapter) == [2, 2])
        #expect(mapIndexes.map(\.corpusIdentifier) == ["XMF", "XMF"])
        #expect(mapIndexes.map(\.sourceIndex?.identifier) == ["XMF", "XMF"])
    }

    @Test
    func `commit(_:) replaces the source imported before`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let firstID = try await librarian.stage(
            Self.xmf,
            version: "1",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Bailiff", source: "XMF")], entity: .creature, for: firstID)
        try await librarian.commit([firstID])

        let otherID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let secondID = try await librarian.stage(
            Self.xmf,
            version: "2",
            isRequired: false,
            requirements: [],
            from: otherID,
        )
        try await librarian.stage(
            [Creature.preview("Goblin Bailiff Boss", source: "XMF")],
            entity: .creature,
            for: secondID,
        )

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.version) == ["1"])

        try await librarian.commit([secondID])

        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.version) == ["2"])
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .creature))
            .map(\.name) == ["Goblin Bailiff Boss"])
        #expect(try modelContext.fetchCount(FetchDescriptor<EntityIndex>()) == 1)
    }

    @Test(arguments: [(false, false), (true, true)])
    func `commit(_:) keeps a replaced source imported for itself`(wasRequired: Bool, isRequired: Bool) async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let firstID = try await librarian.stage(
            Self.xmf,
            version: "1",
            isRequired: wasRequired,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([firstID])

        let secondID = try await librarian.stage(
            Self.xmf,
            version: "2",
            isRequired: true,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([secondID])

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
        #expect(sourceIndexes.map(\.version) == ["2"])
        #expect(sourceIndexes.map(\.isRequired) == [isRequired])
    }

    @Test
    func `discard(_:) removes staged sources and leaves the imported one`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let firstID = try await librarian.stage(
            Self.xmf,
            version: "1",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Bailiff", source: "XMF")], entity: .creature, for: firstID)
        try await librarian.commit([firstID])

        let secondID = try await librarian.stage(
            Self.xmf,
            version: "2",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(
            [Creature.preview("Goblin Bailiff Boss", source: "XMF")],
            entity: .creature,
            for: secondID,
        )
        try await librarian.discard([secondID, firstID])

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.version) == ["1"])
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetchCount(FetchDescriptor<EntityIndex>()) == 1)
    }

    @Test
    func `remove(_:artworkIn:) removes an imported source and its content`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Bailiff", source: "XMF")], entity: .creature, for: sourceID)
        try await librarian.commit([sourceID])

        try await librarian.remove(["XMF"], artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetchCount(FetchDescriptor<SourceIndex>()) == 0)
        #expect(try modelContext.fetchCount(FetchDescriptor<EntityIndex>()) == 0)
        #expect(try modelContext.fetchCount(FetchDescriptor<OriginIndex>()) == 1)
    }

    @Test
    func `remove(_:artworkIn:) removes the sources that require a source with it`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: ["XTH"],
            from: originID,
        )
        let xthID = try await librarian.stage(
            Source(name: "Tenant's Handbook (2024)", identifier: "XTH", kind: .book(.core)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        let mfID = try await librarian.stage(Self.mf, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmfID, xthID, mfID])

        try await librarian.remove(["XTH"], artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MF"])
    }

    @Test
    func `remove(_:artworkIn:) removes the sources that only a source requires with it`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Leaky Portal", identifier: "TftLP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["MF", "VVC"],
            from: originID,
        )
        let mfID = try await librarian.stage(Self.mf, version: nil, isRequired: true, requirements: [], from: originID)
        let vvcID = try await librarian.stage(
            Source(name: "Volumes of Vague Complaints", identifier: "VVC", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, mfID, vvcID])

        try await librarian.remove(["TftLP"], artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MF"])
    }

    @Test
    func `remove(_:artworkIn:) removes the artwork that no other source has`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // A creature of one source uses the token of the other.
        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(
            artworkAt: [
                "covers/XMF.webp",
                "bestiary/tokens/XMF/Goblin Bailiff.webp",
                "bestiary/tokens/MF/Goblin Bailiff.webp",
            ],
            for: xmfID,
        )
        let mfID = try await librarian.stage(
            Self.mf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(artworkAt: ["covers/MF.webp", "bestiary/tokens/MF/Goblin Bailiff.webp"], for: mfID)
        try await librarian.commit([xmfID, mfID])

        // A source that is still staged has a token of the first.
        let stagedID = try await librarian.stage(
            Source(name: "Landlord's Guide (2014)", identifier: "LG", kind: .book(.core)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(artworkAt: ["bestiary/tokens/XMF/Goblin Bailiff.webp"], for: stagedID)

        // The artwork of both is kept.
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let paths = [
            "covers/XMF.webp",
            "bestiary/tokens/XMF/Goblin Bailiff.webp",
            "bestiary/tokens/MF/Goblin Bailiff.webp",
            "covers/MF.webp",
        ]
        for path in paths {
            let fileURL = directory.appending(path: path, directoryHint: .notDirectory)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
            )
            try Data("image".utf8).write(to: fileURL)
        }
        let curator = Curator(directory: directory)

        try await librarian.remove(["XMF"], artworkIn: curator)
        #expect(await !curator.hasFile(at: "covers/XMF.webp"))
        #expect(await curator.hasFile(at: "bestiary/tokens/XMF/Goblin Bailiff.webp"))
        #expect(await curator.hasFile(at: "bestiary/tokens/MF/Goblin Bailiff.webp"))
        #expect(await curator.hasFile(at: "covers/MF.webp"))

        try await librarian.remove(["MF"], artworkIn: curator)
        #expect(await !curator.hasFile(at: "bestiary/tokens/MF/Goblin Bailiff.webp"))
        #expect(await !curator.hasFile(at: "covers/MF.webp"))
        #expect(await curator.hasFile(at: "bestiary/tokens/XMF/Goblin Bailiff.webp"))
    }

    @Test
    func `remove(_:artworkIn:) removes the maps of a source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([MapIndexTests.map], chapter: 0, of: "XMF", for: sourceID)
        try await librarian.commit([sourceID])

        try await librarian.remove(["XMF"], artworkIn: Self.curator())

        #expect(try ModelContext(modelContainer).fetchCount(FetchDescriptor<MapIndex>()) == 0)
    }

    @Test
    func `remove(_:artworkIn:) removes the magic items made from the mundane items of a source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // A flaming newspaper is printed as a magic rolled newspaper, where an overdue one is made by a magic variant.
        let decoder = JSONDecoder()
        let newspaper = try decoder.decode(Item.self, from: Data(#"{"name": "Rolled Newspaper", "source": "TH"}"#.utf8))
        let flamingNewspaper = try decoder.decode(Item.self, from: Data("""
        {"name": "Flaming Rolled Newspaper", "source": "LG", "baseItem": "rolled newspaper|th"}
        """.utf8))
        let overdueNewspaper = try decoder.decode(Item.self, from: Data("""
        {
            "name": "Overdue Rolled Newspaper",
            "source": "LG",
            "baseItem": "rolled newspaper|th",
            "_magicVariant": {"name": "Overdue Weapon", "source": "LG"}
        }
        """.utf8))

        let originID = try await librarian.index(of: Self.origin)
        let th = Source(name: "Tenant's Handbook (2014)", identifier: "TH", kind: .book(.core))
        let lg = Source(name: "Landlord's Guide (2014)", identifier: "LG", kind: .book(.core))
        let thID = try await librarian.stage(th, version: nil, isRequired: false, requirements: [], from: originID)
        let lgID = try await librarian.stage(lg, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.stage([newspaper], entity: .baseItem, for: thID)
        try await librarian.stage([flamingNewspaper, overdueNewspaper], entity: .item, for: lgID)
        try await librarian.commit([thID, lgID])

        try await librarian.remove(["TH"], artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["LG"])
        #expect(try modelContext.fetch(FetchDescriptor<EntityIndex>()).map(\.name) == ["Flaming Rolled Newspaper"])
    }

    @Test
    func `removeOrigin(_:artworkIn:) removes an origin with its sources, staged or imported`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Bailiff", source: "XMF")], entity: .creature, for: xmfID)
        try await librarian.commit([xmfID])
        _ = try await librarian.stage(Self.mf, version: nil, isRequired: false, requirements: [], from: originID)

        try await librarian.removeOrigin(originID, artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetchCount(FetchDescriptor<OriginIndex>()) == 0)
        #expect(try modelContext.fetchCount(FetchDescriptor<SourceIndex>()) == 0)
        #expect(try modelContext.fetchCount(FetchDescriptor<EntityIndex>()) == 0)
    }

    @Test
    func `removeOrigin(_:artworkIn:) removes the sources of other origins that require its sources`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // One source of the other origin requires a source of the origin, and one doesn't.
        let originID = try await librarian.index(of: Self.origin)
        let otherOriginID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let xthID = try await librarian.stage(
            Source(name: "Tenant's Handbook (2024)", identifier: "XTH", kind: .book(.core)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: ["XTH"],
            from: otherOriginID,
        )
        let mfID = try await librarian.stage(
            Self.mf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: otherOriginID,
        )
        try await librarian.commit([xthID, xmfID, mfID])

        try await librarian.removeOrigin(originID, artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetchCount(FetchDescriptor<OriginIndex>()) == 1)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MF"])
    }

    @Test
    func `removeOrigin(_:artworkIn:) removes the artwork of its sources`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(artworkAt: ["covers/XMF.webp"], for: xmfID)
        try await librarian.commit([xmfID])

        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appending(path: "covers/XMF.webp", directoryHint: .notDirectory)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        try Data("image".utf8).write(to: fileURL)
        let curator = Curator(directory: directory)

        try await librarian.removeOrigin(originID, artworkIn: curator)

        #expect(await !curator.hasFile(at: "covers/XMF.webp"))
    }

    @Test
    func `removeOrigin(_:artworkIn:) throws for an origin that isn't in the store`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        try await librarian.removeOrigin(originID, artworkIn: Self.curator())

        await #expect(throws: LibrarianError.self) {
            try await librarian.removeOrigin(originID, artworkIn: Self.curator())
        }
    }

    @Test
    func `currentSources(among:at:from:) is the imported sources with no update`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let otherOriginID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: "2.42.0",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        _ = try await librarian.stage(Self.mf, version: "2.42.0", isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmfID])

        let sources: Set = ["MF", "TH", "XMF"]
        #expect(try await librarian.currentSources(among: sources, at: "2.42.0", from: originID) == ["XMF"])
        #expect(try await librarian.currentSources(among: sources, at: "2.43.0", from: originID).isEmpty)
        #expect(try await librarian.currentSources(among: sources, at: "2.43.0", from: otherOriginID) == ["XMF"])
    }

    @Test
    func `importedSources() is the sources that are imported`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        _ = try await librarian.stage(Self.mf, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmfID])

        #expect(try await librarian.importedSources() == ["XMF"])
    }

    @Test
    func `parents(of:in:as:) is the imported content of the given sources`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let mfID = try await librarian.stage(Self.mf, version: nil, isRequired: false, requirements: [], from: originID)
        let goblin = Creature.preview("Goblin Bailiff", source: "XMF")
        let beholder = Creature.preview("Beholden", source: "MF")
        try await librarian.stage([goblin], entity: .creature, for: xmfID)
        try await librarian.stage([beholder], entity: .creature, for: mfID)
        try await librarian.commit([xmfID, mfID])

        let parents = try await librarian.parents(of: .creature, in: ["XMF"], as: Creature.self)
        #expect(parents as? [Creature] == [goblin])
    }

    @Test
    func `sourcesRemoved(with:) has the imported sources that require a source, or one that does`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // The adventure requires a source that requires the rulebook.
        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: ["XTH"],
            from: originID,
        )
        let adventureID = try await librarian.stage(
            Source(name: "Debt Delves", identifier: "DeDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["XMF"],
            from: originID,
        )
        let mfID = try await librarian.stage(Self.mf, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmfID, adventureID, mfID])

        #expect(try await librarian.sourcesRemoved(with: ["XTH"]) == ["XMF", "DeDe"])
        #expect(try await librarian.sourcesRemoved(with: ["XMF", "MF"]) == ["DeDe"])
        #expect(try await librarian.sourcesRemoved(with: ["DeDe"]).isEmpty)
    }

    @Test
    func `sourcesRemoved(with:) has the sources that only those removed require`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // The adventure requires a supplement that requires another, and a second adventure requires a third.
        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Leaky Portal", identifier: "TftLP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["VVC"],
            from: originID,
        )
        let vvcID = try await librarian.stage(
            Source(name: "Volumes of Vague Complaints", identifier: "VVC", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: ["MaTF"],
            from: originID,
        )
        let mtofID = try await librarian.stage(
            Source(name: "Marty's Tome of Fees", identifier: "MaTF", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        let otherAdventureID = try await librarian.stage(
            Source(name: "Debt Delves", identifier: "DeDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["GtE"],
            from: originID,
        )
        let gteID = try await librarian.stage(
            Source(name: "Guide to Escrow", identifier: "GtE", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, vvcID, mtofID, otherAdventureID, gteID])

        #expect(try await librarian.sourcesRemoved(with: ["TftLP"]) == ["VVC", "MaTF"])
    }

    @Test
    func `sourcesRemoved(with:) leaves a source that another still requires`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Leaky Portal", identifier: "TftLP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["VVC"],
            from: originID,
        )
        let otherAdventureID = try await librarian.stage(
            Source(name: "Debt Delves", identifier: "DeDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["VVC"],
            from: originID,
        )
        let vvcID = try await librarian.stage(
            Source(name: "Volumes of Vague Complaints", identifier: "VVC", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, otherAdventureID, vvcID])

        #expect(try await librarian.sourcesRemoved(with: ["TftLP"]).isEmpty)
        #expect(try await librarian.sourcesRemoved(with: ["TftLP", "DeDe"]) == ["VVC"])
    }

    @Test
    func `sourcesRemoved(with:) leaves a core rulebook, and a source the user chose`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // The adventure requires a core rulebook that was imported for it, and a supplement that the user chose.
        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Leaky Portal", identifier: "TftLP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["MF", "VVC"],
            from: originID,
        )
        let mfID = try await librarian.stage(Self.mf, version: nil, isRequired: true, requirements: [], from: originID)
        let vvcID = try await librarian.stage(
            Source(name: "Volumes of Vague Complaints", identifier: "VVC", kind: .book(.supplement)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, mfID, vvcID])

        #expect(try await librarian.sourcesRemoved(with: ["TftLP"]).isEmpty)
    }

    @Test
    func `sourcesRemoved(withOrigin:) has its imported sources, and those of other origins that go with them`()
        async throws
    {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // One source of the other origin requires a source of the origin, and one doesn't.
        let originID = try await librarian.index(of: Self.origin)
        let otherOriginID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let xthID = try await librarian.stage(
            Source(name: "Tenant's Handbook (2024)", identifier: "XTH", kind: .book(.core)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: ["XTH"],
            from: otherOriginID,
        )
        let mfID = try await librarian.stage(
            Self.mf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: otherOriginID,
        )
        try await librarian.commit([xthID, xmfID, mfID])
        _ = try await librarian.stage(
            Source(name: "Debt Delves", identifier: "DeDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )

        #expect(try await librarian.sourcesRemoved(withOrigin: originID) == ["XTH", "XMF"])
        #expect(try await librarian.sourcesRemoved(withOrigin: otherOriginID) == ["XMF", "MF"])
    }

    @Test
    func `unusedCoreRulebooks(without:) has the core rulebooks of an edition with no other source left`()
        async throws
    {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sources = [
            Source(name: "Monster Manifest (2014)", identifier: "MF", kind: .book(.core), edition: .legacy),
            Source(name: "Tenant's Handbook (2014)", identifier: "TH", kind: .book(.core), edition: .legacy),
            Source(name: "Volumes of Vague Complaints", identifier: "VVC", kind: .book(.supplement), edition: .legacy),
            Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core), edition: .modern),
            Source(name: "Debt Delves", identifier: "DeDe", kind: .other, edition: .modern),
        ]
        var sourceIDs = [PersistentIdentifier]()
        for source in sources {
            try await sourceIDs.append(
                librarian.stage(source, version: nil, isRequired: false, requirements: [], from: originID),
            )
        }
        try await librarian.commit(sourceIDs)

        #expect(try await librarian.unusedCoreRulebooks(without: ["VVC"]) == ["MF", "TH"])
        #expect(try await librarian.unusedCoreRulebooks(without: ["VVC", "DeDe"]) == ["MF", "TH", "XMF"])
        #expect(try await librarian.unusedCoreRulebooks(without: ["MF", "VVC"]) == ["TH"])
    }

    @Test
    func `unusedCoreRulebooks(without:) leaves core rulebooks that a source left uses`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // One supplement of the edition is left, and a source of no edition requires a rulebook of the other.
        let originID = try await librarian.index(of: Self.origin)
        let mfID = try await librarian.stage(
            Source(name: "Monster Manifest (2014)", identifier: "MF", kind: .book(.core), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let vvcID = try await librarian.stage(
            Source(name: "Volumes of Vague Complaints", identifier: "VVC", kind: .book(.supplement), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let mtofID = try await librarian.stage(
            Source(name: "Marty's Tome of Fees", identifier: "MaTF", kind: .book(.supplement), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let xmfID = try await librarian.stage(
            Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core), edition: .modern),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let adventureID = try await librarian.stage(
            Source(name: "Debt Delves", identifier: "DeDe", kind: .other, edition: .modern),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let homebrewID = try await librarian.stage(
            Source(name: "Homebrew Bestiary", identifier: "HB", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["XMF"],
            from: originID,
        )
        try await librarian.commit([mfID, vvcID, mtofID, xmfID, adventureID, homebrewID])

        #expect(try await librarian.unusedCoreRulebooks(without: ["VVC"]).isEmpty)
        #expect(try await librarian.unusedCoreRulebooks(without: ["DeDe"]).isEmpty)
        #expect(try await librarian.unusedCoreRulebooks(without: ["DeDe", "HB"]) == ["XMF"])
    }

    @Test
    func `unusedCoreRulebooks(without:) leaves the core rulebooks of an edition nothing is removed from`()
        async throws
    {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let mfID = try await librarian.stage(
            Source(name: "Monster Manifest (2014)", identifier: "MF", kind: .book(.core), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let adventureID = try await librarian.stage(
            Source(name: "Debt Delves", identifier: "DeDe", kind: .other, edition: .modern),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([mfID, adventureID])

        #expect(try await librarian.unusedCoreRulebooks(without: ["DeDe"]).isEmpty)
    }

    @Test
    func `dependents(of:from:) is the sources imported from an origin that require any source`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let otherOriginID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: ["XTH"],
            from: originID,
        )
        let mfID = try await librarian.stage(
            Self.mf,
            version: nil,
            isRequired: false,
            requirements: ["TH"],
            from: otherOriginID,
        )
        try await librarian.commit([xmfID, mfID])

        #expect(try await librarian.dependents(of: ["TH", "XTH"], from: originID) == ["XMF"])
        #expect(try await librarian.dependents(of: ["TH", "XTH"], from: otherOriginID) == ["MF"])
        #expect(try await librarian.dependents(of: ["XMF"], from: originID).isEmpty)
    }

    @Test
    func `sources(holding:from:) is the sources imported from an origin that hold a kind of content`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let otherOriginID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let mfID = try await librarian.stage(Self.mf, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.stage([Creature.preview("Goblin Bailiff", source: "XMF")], entity: .creature, for: xmfID)
        try await librarian.commit([xmfID, mfID])

        #expect(try await librarian.sources(holding: .creature, from: originID) == ["XMF"])
        #expect(try await librarian.sources(holding: .spell, from: originID).isEmpty)
        #expect(try await librarian.sources(holding: .creature, from: otherOriginID).isEmpty)
    }

    @Test
    func `requirements(of:) is what each imported source requires`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let xmfID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: ["XLG", "XTH"],
            from: originID,
        )
        let mfID = try await librarian.stage(Self.mf, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmfID, mfID])

        #expect(try await librarian.requirements(of: ["MF", "TH", "XMF"]) == ["MF": [], "XMF": ["XLG", "XTH"]])
    }

    @Test
    func `stage(_:entity:for:) throws for a source no longer in the store`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.discard([sourceID])

        await #expect(throws: LibrarianError.self) {
            try await librarian.stage(
                [Creature.preview("Goblin Bailiff", source: "XMF")],
                entity: .creature,
                for: sourceID,
            )
        }
    }

    @Test
    func `stage(_:entity:for:) stores content that has no edition`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmf,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )

        let trinket = Trinket(name: "Bauble", source: "XMF")
        try await librarian.stage([trinket], entity: .item, for: sourceID)
        try await librarian.commit([sourceID])

        let entityIndex = try #require(ModelContext(modelContainer).fetch(FetchDescriptor<EntityIndex>()).first)
        #expect(entityIndex.name == "Bauble")
        #expect(entityIndex.edition == nil)
        #expect(try entityIndex.content(as: Trinket.self) == trinket)
    }
}

/// Content that has no edition.
private struct Trinket: CodableContent {
    static let entity: Entity = .item

    /// Name of the content.
    var name: String

    /// Source identifier this content comes from.
    var source: String
}
