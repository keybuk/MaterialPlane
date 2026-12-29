//
//  ImporterTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import SwiftData
import Testing
@testable import MaterialPlane

struct ImporterTests {
    /// Files of 5etools that hold content for every source, each with nothing in it but the listing of one book.
    static let files = [
        "data/actions.json": #"{"action": []}"#,
        "data/adventures.json": #"{"adventure": []}"#,
        "data/bestiary/legendarygroups.json": #"{"legendaryGroup": []}"#,
        "data/books.json": """
        {
            "book": [
                {
                    "name": "Monster Manual (2025)",
                    "id": "XMM",
                    "source": "XMM",
                    "group": "core",
                    "published": "2025-02-18",
                    "contents": []
                }
            ]
        }
        """,
        "data/conditionsdiseases.json": #"{"condition": [], "disease": [], "status": []}"#,
        "data/decks.json": #"{"deck": [], "card": []}"#,
        "data/items-base.json": #"{"baseitem": []}"#,
        "data/items.json": #"{"item": [], "itemGroup": []}"#,
        "data/loot.json": """
        {
            "individual": [],
            "hoard": [],
            "gems": [],
            "artObjects": [],
            "magicItems": [],
            "dragonMundaneItems": []
        }
        """,
        "data/magicvariants.json": #"{"magicvariant": []}"#,
        "data/objects.json": #"{"object": []}"#,
        "data/senses.json": #"{"sense": []}"#,
        "data/skills.json": #"{"skill": []}"#,
        "data/spells/index.json": "{}",
        "data/trapshazards.json": #"{"trap": [], "hazard": []}"#,
        "data/variantrules.json": #"{"variantrule": []}"#,
        "data/vehicles.json": #"{"vehicle": [], "vehicleUpgrade": []}"#,
    ]

    static let mm = Source(name: "Monster Manual (2014)", identifier: "MM", kind: .book(.core))
    static let mp = Source(name: "Material Plane", identifier: "$MP", kind: .other)
    static let phb = Source(name: "Player's Handbook (2014)", identifier: "PHB", kind: .book(.core))
    static let xmm = Source(name: "Monster Manual (2025)", identifier: "XMM", kind: .book(.core))

    /// Folder of 5etools data, removed when the test is done with it.
    private let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)

    /// Store in memory that the tests import into.
    private let modelContainer: ModelContainer

    /// Write a folder holding the bestiary of the preview content, and little of any other kind.
    init() throws {
        modelContainer = try ModelContainer(
            for: OriginIndex.self,
            SourceIndex.self,
            EntityIndex.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true),
        )

        let fileManager = FileManager.default
        let dataURL = folderURL.appending(path: "data", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: dataURL, withIntermediateDirectories: true)
        try fileManager.copyItem(
            at: URL.previewContent.appending(path: Bestiary.jsonBasePath, directoryHint: .isDirectory),
            to: folderURL.appending(path: Bestiary.jsonBasePath, directoryHint: .isDirectory),
        )
        try fileManager.createDirectory(
            at: folderURL.appending(path: Spells.jsonBasePath, directoryHint: .isDirectory),
            withIntermediateDirectories: true,
        )
        for (path, json) in Self.files {
            try Data(json.utf8).write(to: folderURL.appending(path: path, directoryHint: .notDirectory))
        }
    }

    /// Returns an importer of a catalog of the folder.
    /// - Parameters:
    ///   - sources: Sources that the catalog offers.
    ///   - version: Version of the catalog.
    /// - Returns: Importer into the store of the tests.
    private func importer(
        sources: [Source] = [Self.mm, Self.mp, Self.phb, Self.xmm],
        version: String = "2.42.0",
    ) -> Importer {
        Importer(
            catalog: Catalog(origin: .folder(folderURL), sources: sources, version: version),
            librarian: Librarian(modelContainer: modelContainer),
        )
    }

    /// Returns progress for an import whose progress isn't being tested.
    /// - Returns: Progress of a manager that nothing watches.
    private func progress() -> Subprogress {
        ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
    }

    @Test
    func `run(_:progress:) imports a source with its content`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMM"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)

        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
        let sourceIndex = try #require(sourceIndexes.first)
        #expect(sourceIndexes.count == 1)
        #expect(sourceIndex.identifier == "XMM")
        #expect(sourceIndex.version == "2.42.0")
        #expect(!sourceIndex.isRequired)
        #expect(try sourceIndex.originIndex?.origin == .folder(folderURL))

        let creatures = sourceIndex.entityIndexes.filter { $0.entity == .creature }
        #expect(creatures.contains { $0.name == "Goblin Warrior" })
        #expect(creatures.allSatisfy { $0.source == "XMM" })

        let books = sourceIndex.entityIndexes.filter { $0.entity == .book }
        #expect(books.map(\.name) == ["Monster Manual (2025)"])
    }

    @Test
    func `run(_:progress:) imports the sources that a source requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer().run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM"])
        #expect(sourceIndexes.map(\.isRequired) == [false, true])
        #expect(sourceIndexes.map(\.requirements) == [["MM"], []])
        #expect(sourceIndexes.allSatisfy { !$0.entityIndexes.isEmpty })
    }

    @Test
    func `run(_:progress:) copies from a required source that is already imported`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["MM"]), progress: progress())

        // The files of the source are gone, so its content can only come from the store.
        try FileManager.default.removeItem(
            at: folderURL.appending(path: "\(Bestiary.jsonBasePath)/bestiary-mm.json"),
        )
        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer().run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
        #expect(sourceIndexes.allSatisfy { !$0.entityIndexes.isEmpty })
    }

    @Test
    func `run(_:progress:) imports a required source again when it has an update`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["MM"]), progress: progress())

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer(version: "2.43.0").run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
    }

    @Test
    func `run(_:progress:) throws for a parent whose source isn't in the batch`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let error = try await #require(throws: ContentLoaderError.self) {
            try await importer().run(Manifest(sources: ["$MP"]), progress: progress())
        }
        #expect(error.path == "\(Bestiary.jsonBasePath)/bestiary-$mp.json")
        #expect((error.underlyingError as? UnresolvedCopiesError)?.sources[.creature] == ["MM"])

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)
    }

    @Test
    func `run(_:progress:) imports the templates that creatures apply`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["PHB"]), progress: progress())

        let templates = try ModelContext(modelContainer).fetch(EntityIndex.fetchDescriptor(entity: .creatureTemplate))
        #expect(templates.map(\.name) == ["Drow"])
    }

    @Test
    func `run(_:progress:) records the kinds of content it can't import`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var xmm = Self.xmm
        xmm.counts = [.class: 2, .creature: 3]
        try await importer(sources: [xmm]).run(Manifest(sources: ["XMM"]), progress: progress())

        let sourceIndex = try #require(
            ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported()).first,
        )
        #expect(sourceIndex.skippedEntities == [.class])
    }

    @Test
    func `run(_:progress:) completes its progress`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let manager = ProgressManager(totalCount: 1)
        try await importer().run(Manifest(sources: ["XMM"]), progress: manager.subprogress(assigningCount: 1))

        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `run(_:progress:) throws for a source the catalog doesn't list`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let error = await #expect(throws: ImporterError.self) {
            try await importer().run(Manifest(sources: ["XMM", "XPHB"]), progress: progress())
        }
        #expect(error == .unlisted("XPHB"))

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)
    }

    @Test
    func `run(_:progress:) discards what it staged when a file can't be read`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try FileManager.default.removeItem(at: folderURL.appending(path: "data/senses.json"))

        await #expect(throws: ContentLoaderError.self) {
            try await importer().run(Manifest(sources: ["XMM"]), progress: progress())
        }

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)
        #expect(try modelContext.fetch(FetchDescriptor<EntityIndex>()).isEmpty)
    }

    @Test
    func `run(_:progress:) leaves what was imported before when it fails`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["MM"]), progress: progress())

        try FileManager.default.removeItem(at: folderURL.appending(path: "data/senses.json"))
        await #expect(throws: ContentLoaderError.self) {
            try await importer().run(Manifest(sources: ["MM", "XMM"]), progress: progress())
        }

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MM"])
    }

    @Test
    func `run(_:progress:) imports nothing when it is cancelled`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let importer = importer()
        let task = Task {
            try await importer.run(Manifest(sources: ["XMM"]), progress: progress())
        }
        task.cancel()
        await #expect(throws: CancellationError.self) {
            try await task.value
        }

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)
    }
}
