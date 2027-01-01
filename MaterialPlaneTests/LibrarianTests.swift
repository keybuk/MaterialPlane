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
    static let mm = Source(name: "Monster Manual (2014)", identifier: "MM", kind: .book(.core))
    static let xmm = Source(name: "Monster Manual (2025)", identifier: "XMM", kind: .book(.core))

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

    /// Imports the Monster Manual from the origin of the suite at version 2.42.0.
    /// - Parameter librarian: Librarian of the store to import it into.
    /// - Returns: Identifier of the index of the origin.
    /// - Throws: An error if the store can't be saved.
    private func importXMM(with librarian: Librarian) async throws -> PersistentIdentifier {
        let originID = try await librarian.index(of: Self.origin.with(version: "2.42.0"))
        let sourceID = try await librarian.stage(
            Self.xmm,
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
            Self.mm,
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
            Self.mm,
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
        let originID = try await importXMM(with: librarian)
        #expect(try await librarian.catalogsWithUpdates().isEmpty)

        try await librarian.record(Self.origin.with(version: "2.43.0"), for: originID)
        #expect(try await librarian.catalogsWithUpdates() == [Self.origin.name])
    }

    @Test
    func `catalogsWithUpdates(cache:) names another catalog of a later version that offers the source`() async throws {
        let folderURL = try catalogFolder(version: "2.42.1", offering: "XMM")
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let librarian = try Librarian(modelContainer: Self.modelContainer())
        _ = try await importXMM(with: librarian)
        let otherID = try await librarian.index(of: .folder(folderURL))
        try await librarian.record(.folder(folderURL, version: "2.42.0"), for: otherID)
        #expect(try await librarian.catalogsWithUpdates().isEmpty)

        try await librarian.record(.folder(folderURL, version: "2.42.1"), for: otherID)
        #expect(try await librarian.catalogsWithUpdates() == [Origin.folder(folderURL).name])
    }

    @Test
    func `catalogsWithUpdates(cache:) leaves out a later catalog that doesn't offer the source`() async throws {
        let folderURL = try catalogFolder(version: "2.42.1", offering: "XPHB")
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let librarian = try Librarian(modelContainer: Self.modelContainer())
        _ = try await importXMM(with: librarian)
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
            Self.mm,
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
            Self.xmm,
            version: "2.42.0",
            isRequired: false,
            requirements: ["XPHB"],
            from: originID,
        )

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)

        let sourceIndex = try #require(modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).first)
        #expect(sourceIndex.identifier == "XMM")
        #expect(sourceIndex.version == "2.42.0")
        #expect(sourceIndex.requirements == ["XPHB"])
        #expect(try sourceIndex.originIndex?.origin == Self.origin)
    }

    @Test
    func `commit(_:) imports staged sources with their content`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(
            [Creature.preview("Goblin Warrior", source: "XMM"), Creature.preview("Goblin Boss", source: "XMM")],
            entity: .creature,
            for: sourceID,
        )
        try await librarian.stage(artworkAt: ["covers/XMM.webp"], for: sourceID)
        try await librarian.skip([.spell], for: sourceID)

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .creature)).isEmpty)

        try await librarian.commit([sourceID])

        let entityIndexes = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .creature))
        #expect(entityIndexes.map(\.name) == ["Goblin Boss", "Goblin Warrior"])

        let sourceIndex = try #require(modelContext.fetch(SourceIndex.fetchDescriptorForImported()).first)
        #expect(sourceIndex.artworkPaths == ["covers/XMM.webp"])
        #expect(sourceIndex.skippedEntities == [.spell])
    }

    @Test
    func `commit(_:) imports the book of a staged source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([EntityIndexTests.book()], entity: .book, for: sourceID)
        try await librarian.commit([sourceID])

        let modelContext = ModelContext(modelContainer)
        let entityIndexes = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .book))
        #expect(entityIndexes.map(\.name) == ["Monster Manual (2025)"])
        #expect(entityIndexes.first?.sourceIndex?.identifier == "XMM")
    }

    @Test
    func `commit(_:) imports the maps of a staged source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([MapIndexTests.map, MapIndexTests.playerMap], chapter: 2, of: "XMM", for: sourceID)
        try await librarian.commit([sourceID])

        let mapIndexes = try ModelContext(modelContainer).fetch(FetchDescriptor<MapIndex>(sortBy: [.init(\.title)]))
        #expect(mapIndexes.map(\.identifier) == ["00a", nil])
        #expect(mapIndexes.map(\.chapter) == [2, 2])
        #expect(mapIndexes.map(\.corpusIdentifier) == ["XMM", "XMM"])
        #expect(mapIndexes.map(\.sourceIndex?.identifier) == ["XMM", "XMM"])
    }

    @Test
    func `commit(_:) replaces the source imported before`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let firstID = try await librarian.stage(
            Self.xmm,
            version: "1",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Warrior", source: "XMM")], entity: .creature, for: firstID)
        try await librarian.commit([firstID])

        let otherID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let secondID = try await librarian.stage(
            Self.xmm,
            version: "2",
            isRequired: false,
            requirements: [],
            from: otherID,
        )
        try await librarian.stage([Creature.preview("Goblin Boss", source: "XMM")], entity: .creature, for: secondID)

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.version) == ["1"])

        try await librarian.commit([secondID])

        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.version) == ["2"])
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .creature)).map(\.name) == ["Goblin Boss"])
        #expect(try modelContext.fetchCount(FetchDescriptor<EntityIndex>()) == 1)
    }

    @Test(arguments: [(false, false), (true, true)])
    func `commit(_:) keeps a replaced source imported for itself`(wasRequired: Bool, isRequired: Bool) async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let firstID = try await librarian.stage(
            Self.xmm,
            version: "1",
            isRequired: wasRequired,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([firstID])

        let secondID = try await librarian.stage(
            Self.xmm,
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
            Self.xmm,
            version: "1",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Warrior", source: "XMM")], entity: .creature, for: firstID)
        try await librarian.commit([firstID])

        let secondID = try await librarian.stage(
            Self.xmm,
            version: "2",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Boss", source: "XMM")], entity: .creature, for: secondID)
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
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Warrior", source: "XMM")], entity: .creature, for: sourceID)
        try await librarian.commit([sourceID])

        try await librarian.remove(["XMM"], artworkIn: Self.curator())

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
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: ["XPHB"],
            from: originID,
        )
        let xphbID = try await librarian.stage(
            Source(name: "Player's Handbook (2024)", identifier: "XPHB", kind: .book(.core)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        let mmID = try await librarian.stage(Self.mm, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmmID, xphbID, mmID])

        try await librarian.remove(["XPHB"], artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MM"])
    }

    @Test
    func `remove(_:artworkIn:) removes the sources that only a source requires with it`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Yawning Portal", identifier: "TftYP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["MM", "VGM"],
            from: originID,
        )
        let mmID = try await librarian.stage(Self.mm, version: nil, isRequired: true, requirements: [], from: originID)
        let vgmID = try await librarian.stage(
            Source(name: "Volo's Guide to Monsters", identifier: "VGM", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, mmID, vgmID])

        try await librarian.remove(["TftYP"], artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MM"])
    }

    @Test
    func `remove(_:artworkIn:) removes the artwork that no other source has`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // A creature of one source uses the token of the other.
        let originID = try await librarian.index(of: Self.origin)
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(
            artworkAt: ["covers/XMM.webp", "bestiary/tokens/XMM/Goblin Warrior.webp", "bestiary/tokens/MM/Goblin.webp"],
            for: xmmID,
        )
        let mmID = try await librarian.stage(
            Self.mm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(artworkAt: ["covers/MM.webp", "bestiary/tokens/MM/Goblin.webp"], for: mmID)
        try await librarian.commit([xmmID, mmID])

        // A source that is still staged has a token of the first.
        let stagedID = try await librarian.stage(
            Source(name: "Dungeon Master's Guide (2014)", identifier: "DMG", kind: .book(.core)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(artworkAt: ["bestiary/tokens/XMM/Goblin Warrior.webp"], for: stagedID)

        // The artwork of both is kept.
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let paths = [
            "covers/XMM.webp",
            "bestiary/tokens/XMM/Goblin Warrior.webp",
            "bestiary/tokens/MM/Goblin.webp",
            "covers/MM.webp",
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

        try await librarian.remove(["XMM"], artworkIn: curator)
        #expect(await !curator.hasFile(at: "covers/XMM.webp"))
        #expect(await curator.hasFile(at: "bestiary/tokens/XMM/Goblin Warrior.webp"))
        #expect(await curator.hasFile(at: "bestiary/tokens/MM/Goblin.webp"))
        #expect(await curator.hasFile(at: "covers/MM.webp"))

        try await librarian.remove(["MM"], artworkIn: curator)
        #expect(await !curator.hasFile(at: "bestiary/tokens/MM/Goblin.webp"))
        #expect(await !curator.hasFile(at: "covers/MM.webp"))
        #expect(await curator.hasFile(at: "bestiary/tokens/XMM/Goblin Warrior.webp"))
    }

    @Test
    func `remove(_:artworkIn:) removes the maps of a source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([MapIndexTests.map], chapter: 0, of: "XMM", for: sourceID)
        try await librarian.commit([sourceID])

        try await librarian.remove(["XMM"], artworkIn: Self.curator())

        #expect(try ModelContext(modelContainer).fetchCount(FetchDescriptor<MapIndex>()) == 0)
    }

    @Test
    func `remove(_:artworkIn:) removes the magic items made from the mundane items of a source`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // A flame tongue is printed as a magic longsword, where a +1 longsword is made by a magic variant.
        let decoder = JSONDecoder()
        let longsword = try decoder.decode(Item.self, from: Data(#"{"name": "Longsword", "source": "PHB"}"#.utf8))
        let flameTongue = try decoder.decode(Item.self, from: Data("""
        {"name": "Flame Tongue Longsword", "source": "DMG", "baseItem": "longsword|phb"}
        """.utf8))
        let magicLongsword = try decoder.decode(Item.self, from: Data("""
        {
            "name": "+1 Longsword",
            "source": "DMG",
            "baseItem": "longsword|phb",
            "_magicVariant": {"name": "+1 Weapon", "source": "DMG"}
        }
        """.utf8))

        let originID = try await librarian.index(of: Self.origin)
        let phb = Source(name: "Player's Handbook (2014)", identifier: "PHB", kind: .book(.core))
        let dmg = Source(name: "Dungeon Master's Guide (2014)", identifier: "DMG", kind: .book(.core))
        let phbID = try await librarian.stage(phb, version: nil, isRequired: false, requirements: [], from: originID)
        let dmgID = try await librarian.stage(dmg, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.stage([longsword], entity: .baseItem, for: phbID)
        try await librarian.stage([flameTongue, magicLongsword], entity: .item, for: dmgID)
        try await librarian.commit([phbID, dmgID])

        try await librarian.remove(["PHB"], artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["DMG"])
        #expect(try modelContext.fetch(FetchDescriptor<EntityIndex>()).map(\.name) == ["Flame Tongue Longsword"])
    }

    @Test
    func `removeOrigin(_:artworkIn:) removes an origin with its sources, staged or imported`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage([Creature.preview("Goblin Warrior", source: "XMM")], entity: .creature, for: xmmID)
        try await librarian.commit([xmmID])
        _ = try await librarian.stage(Self.mm, version: nil, isRequired: false, requirements: [], from: originID)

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
        let xphbID = try await librarian.stage(
            Source(name: "Player's Handbook (2024)", identifier: "XPHB", kind: .book(.core)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: ["XPHB"],
            from: otherOriginID,
        )
        let mmID = try await librarian.stage(
            Self.mm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: otherOriginID,
        )
        try await librarian.commit([xphbID, xmmID, mmID])

        try await librarian.removeOrigin(originID, artworkIn: Self.curator())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetchCount(FetchDescriptor<OriginIndex>()) == 1)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MM"])
    }

    @Test
    func `removeOrigin(_:artworkIn:) removes the artwork of its sources`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.stage(artworkAt: ["covers/XMM.webp"], for: xmmID)
        try await librarian.commit([xmmID])

        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appending(path: "covers/XMM.webp", directoryHint: .notDirectory)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        try Data("image".utf8).write(to: fileURL)
        let curator = Curator(directory: directory)

        try await librarian.removeOrigin(originID, artworkIn: curator)

        #expect(await !curator.hasFile(at: "covers/XMM.webp"))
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
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: "2.42.0",
            isRequired: false,
            requirements: [],
            from: originID,
        )
        _ = try await librarian.stage(Self.mm, version: "2.42.0", isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmmID])

        let sources: Set = ["MM", "PHB", "XMM"]
        #expect(try await librarian.currentSources(among: sources, at: "2.42.0", from: originID) == ["XMM"])
        #expect(try await librarian.currentSources(among: sources, at: "2.43.0", from: originID).isEmpty)
        #expect(try await librarian.currentSources(among: sources, at: "2.43.0", from: otherOriginID) == ["XMM"])
    }

    @Test
    func `importedSources() is the sources that are imported`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        _ = try await librarian.stage(Self.mm, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmmID])

        #expect(try await librarian.importedSources() == ["XMM"])
    }

    @Test
    func `parents(of:in:as:) is the imported content of the given sources`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let mmID = try await librarian.stage(Self.mm, version: nil, isRequired: false, requirements: [], from: originID)
        let goblin = Creature.preview("Goblin Warrior", source: "XMM")
        let beholder = Creature.preview("Beholder", source: "MM")
        try await librarian.stage([goblin], entity: .creature, for: xmmID)
        try await librarian.stage([beholder], entity: .creature, for: mmID)
        try await librarian.commit([xmmID, mmID])

        let parents = try await librarian.parents(of: .creature, in: ["XMM"], as: Creature.self)
        #expect(parents as? [Creature] == [goblin])
    }

    @Test
    func `sourcesRemoved(with:) has the imported sources that require a source, or one that does`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // The adventure requires a source that requires the rulebook.
        let originID = try await librarian.index(of: Self.origin)
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: ["XPHB"],
            from: originID,
        )
        let adventureID = try await librarian.stage(
            Source(name: "Dragon Delves", identifier: "DrDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["XMM"],
            from: originID,
        )
        let mmID = try await librarian.stage(Self.mm, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmmID, adventureID, mmID])

        #expect(try await librarian.sourcesRemoved(with: ["XPHB"]) == ["XMM", "DrDe"])
        #expect(try await librarian.sourcesRemoved(with: ["XMM", "MM"]) == ["DrDe"])
        #expect(try await librarian.sourcesRemoved(with: ["DrDe"]).isEmpty)
    }

    @Test
    func `sourcesRemoved(with:) has the sources that only those removed require`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // The adventure requires a supplement that requires another, and a second adventure requires a third.
        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Yawning Portal", identifier: "TftYP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["VGM"],
            from: originID,
        )
        let vgmID = try await librarian.stage(
            Source(name: "Volo's Guide to Monsters", identifier: "VGM", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: ["MTF"],
            from: originID,
        )
        let mtfID = try await librarian.stage(
            Source(name: "Mordenkainen's Tome of Foes", identifier: "MTF", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        let otherAdventureID = try await librarian.stage(
            Source(name: "Dragon Delves", identifier: "DrDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["XGE"],
            from: originID,
        )
        let xgeID = try await librarian.stage(
            Source(name: "Xanathar's Guide to Everything", identifier: "XGE", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, vgmID, mtfID, otherAdventureID, xgeID])

        #expect(try await librarian.sourcesRemoved(with: ["TftYP"]) == ["VGM", "MTF"])
    }

    @Test
    func `sourcesRemoved(with:) leaves a source that another still requires`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Yawning Portal", identifier: "TftYP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["VGM"],
            from: originID,
        )
        let otherAdventureID = try await librarian.stage(
            Source(name: "Dragon Delves", identifier: "DrDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["VGM"],
            from: originID,
        )
        let vgmID = try await librarian.stage(
            Source(name: "Volo's Guide to Monsters", identifier: "VGM", kind: .book(.supplement)),
            version: nil,
            isRequired: true,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, otherAdventureID, vgmID])

        #expect(try await librarian.sourcesRemoved(with: ["TftYP"]).isEmpty)
        #expect(try await librarian.sourcesRemoved(with: ["TftYP", "DrDe"]) == ["VGM"])
    }

    @Test
    func `sourcesRemoved(with:) leaves a core rulebook, and a source the user chose`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // The adventure requires a core rulebook that was imported for it, and a supplement that the user chose.
        let originID = try await librarian.index(of: Self.origin)
        let adventureID = try await librarian.stage(
            Source(name: "Tales from the Yawning Portal", identifier: "TftYP", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["MM", "VGM"],
            from: originID,
        )
        let mmID = try await librarian.stage(Self.mm, version: nil, isRequired: true, requirements: [], from: originID)
        let vgmID = try await librarian.stage(
            Source(name: "Volo's Guide to Monsters", identifier: "VGM", kind: .book(.supplement)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([adventureID, mmID, vgmID])

        #expect(try await librarian.sourcesRemoved(with: ["TftYP"]).isEmpty)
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
        let xphbID = try await librarian.stage(
            Source(name: "Player's Handbook (2024)", identifier: "XPHB", kind: .book(.core)),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: ["XPHB"],
            from: otherOriginID,
        )
        let mmID = try await librarian.stage(
            Self.mm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: otherOriginID,
        )
        try await librarian.commit([xphbID, xmmID, mmID])
        _ = try await librarian.stage(
            Source(name: "Dragon Delves", identifier: "DrDe", kind: .other),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )

        #expect(try await librarian.sourcesRemoved(withOrigin: originID) == ["XPHB", "XMM"])
        #expect(try await librarian.sourcesRemoved(withOrigin: otherOriginID) == ["XMM", "MM"])
    }

    @Test
    func `unusedCoreRulebooks(without:) has the core rulebooks of an edition with no other source left`()
        async throws
    {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sources = [
            Source(name: "Monster Manual (2014)", identifier: "MM", kind: .book(.core), edition: .legacy),
            Source(name: "Player's Handbook (2014)", identifier: "PHB", kind: .book(.core), edition: .legacy),
            Source(name: "Volo's Guide to Monsters", identifier: "VGM", kind: .book(.supplement), edition: .legacy),
            Source(name: "Monster Manual (2025)", identifier: "XMM", kind: .book(.core), edition: .modern),
            Source(name: "Dragon Delves", identifier: "DrDe", kind: .other, edition: .modern),
        ]
        var sourceIDs = [PersistentIdentifier]()
        for source in sources {
            try await sourceIDs.append(
                librarian.stage(source, version: nil, isRequired: false, requirements: [], from: originID),
            )
        }
        try await librarian.commit(sourceIDs)

        #expect(try await librarian.unusedCoreRulebooks(without: ["VGM"]) == ["MM", "PHB"])
        #expect(try await librarian.unusedCoreRulebooks(without: ["VGM", "DrDe"]) == ["MM", "PHB", "XMM"])
        #expect(try await librarian.unusedCoreRulebooks(without: ["MM", "VGM"]) == ["PHB"])
    }

    @Test
    func `unusedCoreRulebooks(without:) leaves core rulebooks that a source left uses`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        // One supplement of the edition is left, and a source of no edition requires a rulebook of the other.
        let originID = try await librarian.index(of: Self.origin)
        let mmID = try await librarian.stage(
            Source(name: "Monster Manual (2014)", identifier: "MM", kind: .book(.core), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let vgmID = try await librarian.stage(
            Source(name: "Volo's Guide to Monsters", identifier: "VGM", kind: .book(.supplement), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let mtfID = try await librarian.stage(
            Source(name: "Mordenkainen's Tome of Foes", identifier: "MTF", kind: .book(.supplement), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let xmmID = try await librarian.stage(
            Source(name: "Monster Manual (2025)", identifier: "XMM", kind: .book(.core), edition: .modern),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let adventureID = try await librarian.stage(
            Source(name: "Dragon Delves", identifier: "DrDe", kind: .other, edition: .modern),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let homebrewID = try await librarian.stage(
            Source(name: "Homebrew Bestiary", identifier: "HB", kind: .other),
            version: nil,
            isRequired: false,
            requirements: ["XMM"],
            from: originID,
        )
        try await librarian.commit([mmID, vgmID, mtfID, xmmID, adventureID, homebrewID])

        #expect(try await librarian.unusedCoreRulebooks(without: ["VGM"]).isEmpty)
        #expect(try await librarian.unusedCoreRulebooks(without: ["DrDe"]).isEmpty)
        #expect(try await librarian.unusedCoreRulebooks(without: ["DrDe", "HB"]) == ["XMM"])
    }

    @Test
    func `unusedCoreRulebooks(without:) leaves the core rulebooks of an edition nothing is removed from`()
        async throws
    {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let mmID = try await librarian.stage(
            Source(name: "Monster Manual (2014)", identifier: "MM", kind: .book(.core), edition: .legacy),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let adventureID = try await librarian.stage(
            Source(name: "Dragon Delves", identifier: "DrDe", kind: .other, edition: .modern),
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.commit([mmID, adventureID])

        #expect(try await librarian.unusedCoreRulebooks(without: ["DrDe"]).isEmpty)
    }

    @Test
    func `dependents(of:from:) is the sources imported from an origin that require any source`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let otherOriginID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: ["XPHB"],
            from: originID,
        )
        let mmID = try await librarian.stage(
            Self.mm,
            version: nil,
            isRequired: false,
            requirements: ["PHB"],
            from: otherOriginID,
        )
        try await librarian.commit([xmmID, mmID])

        #expect(try await librarian.dependents(of: ["PHB", "XPHB"], from: originID) == ["XMM"])
        #expect(try await librarian.dependents(of: ["PHB", "XPHB"], from: otherOriginID) == ["MM"])
        #expect(try await librarian.dependents(of: ["XMM"], from: originID).isEmpty)
    }

    @Test
    func `sources(holding:from:) is the sources imported from an origin that hold a kind of content`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let otherOriginID = try await librarian.index(of: .site(URL(filePath: "/other")))
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        let mmID = try await librarian.stage(Self.mm, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.stage([Creature.preview("Goblin Warrior", source: "XMM")], entity: .creature, for: xmmID)
        try await librarian.commit([xmmID, mmID])

        #expect(try await librarian.sources(holding: .creature, from: originID) == ["XMM"])
        #expect(try await librarian.sources(holding: .spell, from: originID).isEmpty)
        #expect(try await librarian.sources(holding: .creature, from: otherOriginID).isEmpty)
    }

    @Test
    func `requirements(of:) is what each imported source requires`() async throws {
        let librarian = try Librarian(modelContainer: Self.modelContainer())

        let originID = try await librarian.index(of: Self.origin)
        let xmmID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: ["XDMG", "XPHB"],
            from: originID,
        )
        let mmID = try await librarian.stage(Self.mm, version: nil, isRequired: false, requirements: [], from: originID)
        try await librarian.commit([xmmID, mmID])

        #expect(try await librarian.requirements(of: ["MM", "PHB", "XMM"]) == ["MM": [], "XMM": ["XDMG", "XPHB"]])
    }

    @Test
    func `stage(_:entity:for:) throws for a source no longer in the store`() async throws {
        let modelContainer = try Self.modelContainer()
        let librarian = Librarian(modelContainer: modelContainer)

        let originID = try await librarian.index(of: Self.origin)
        let sourceID = try await librarian.stage(
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )
        try await librarian.discard([sourceID])

        await #expect(throws: LibrarianError.self) {
            try await librarian.stage(
                [Creature.preview("Goblin Warrior", source: "XMM")],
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
            Self.xmm,
            version: nil,
            isRequired: false,
            requirements: [],
            from: originID,
        )

        let trinket = Trinket(name: "Bauble", source: "XMM")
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
