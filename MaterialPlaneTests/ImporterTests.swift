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
    /// Sources of the preview content, which the catalogs of the tests offer.
    static let sources = Catalog.preview.sources

    /// Images of 5etools, by path from the root of the images: the tokens of one creature, one object and one vehicle,
    /// and the cover of one book.
    private static let images = [
        "bestiary/tokens/XMF/Goblin Bailiff.webp": "Goblin Bailiff",
        "covers/XMF.webp": "Monster Manifest",
        "objects/tokens/LG/Bailiff's Battering Ram.webp": "Bailiff's Battering Ram",
        "vehicles/tokens/LG/Houseboat.webp": "Houseboat",
    ]

    /// Write the data of a folder: that of the preview content, whose sources copy from and require each other as those
    /// of 5etools do.
    /// - Parameter folderURL: URL of the folder to write.
    /// - Throws: An error if the folder can't be written.
    static func writeData(to folderURL: URL) throws {
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        try FileManager.default.copyItem(
            at: URL.previewContent.appending(path: "data", directoryHint: .isDirectory),
            to: folderURL.appending(path: "data", directoryHint: .isDirectory),
        )
    }

    /// Directory that the importers of the tests keep artwork in, removed with the folder.
    private var artworkURL: URL {
        folderURL.appending(path: "Artwork", directoryHint: .isDirectory)
    }

    /// Folder of 5etools data, removed when the test is done with it.
    private let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)

    /// Store in memory that the tests import into.
    private let modelContainer: ModelContainer

    /// Write a folder holding the data of the tests, and the images.
    init() throws {
        modelContainer = try ModelContainer(
            for: OriginIndex.self,
            SourceIndex.self,
            EntityIndex.self,
            MapIndex.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true),
        )

        try Self.writeData(to: folderURL)

        let fileManager = FileManager.default
        let imagesURL = folderURL.appending(path: "img", directoryHint: .isDirectory)
        for (path, contents) in Self.images {
            let fileURL = imagesURL.appending(path: path, directoryHint: .notDirectory)
            try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(contents.utf8).write(to: fileURL)
        }
    }

    /// Returns an importer of a catalog of the folder.
    /// - Parameters:
    ///   - sources: Sources that the catalog offers.
    ///   - version: Version of the catalog.
    /// - Returns: Importer into the store of the tests.
    private func importer(
        sources: [Source] = Self.sources,
        version: String = "2.42.0",
    ) -> Importer {
        Importer(
            catalog: Catalog(origin: .folder(folderURL, version: version), sources: sources),
            librarian: Librarian(modelContainer: modelContainer),
            curator: Curator(directory: artworkURL),
        )
    }

    /// Returns progress for an import whose progress isn't being tested.
    /// - Returns: Progress of a manager that nothing watches.
    private func progress() -> Subprogress {
        ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
    }

    @Test
    func `batchManifest(for:progress:) adds the sources that require a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer().run(manifest, progress: progress())

        let batch = try await importer().batchManifest(for: Manifest(sources: ["MF"]), progress: progress())
        #expect(batch.sources == ["MF", "VVC"])
        #expect(batch.requirements["VVC"] == ["MF"])
    }

    @Test
    func `batchManifest(for:progress:) imports nothing`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let batch = try await importer().batchManifest(for: Manifest(sources: ["MF"]), progress: progress())
        #expect(batch.sources == ["MF"])
        #expect(try ModelContext(modelContainer).fetch(FetchDescriptor<SourceIndex>()).isEmpty)
    }

    @Test
    func `manifest(for:progress:) reads what a source requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let manifest = try await importer().manifest(for: ["VVC"], progress: progress())
        #expect(manifest.sources == ["VVC"])
        #expect(manifest.requirements == ["VVC": ["MF"], "MF": []])
    }

    @Test
    func `manifest(for:progress:) makes a manifest that imports a source with what it requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let importer = importer()
        let manifest = try await importer.manifest(for: ["VVC"], progress: progress())
        try await importer.run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC"])
        #expect(sourceIndexes.map(\.isRequired) == [true, false])
    }

    @Test
    func `manifest(for:progress:) makes a manifest that imports a source with what its lore requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let manifest = try await importer().manifest(for: ["ERLA"], progress: progress())
        #expect(manifest.requirements == ["ERLA": ["MF"], "MF": []])
    }

    @Test
    func `run(_:progress:) imports a source with its content`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMF"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)

        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
        let sourceIndex = try #require(sourceIndexes.first)
        #expect(sourceIndexes.count == 1)
        #expect(sourceIndex.identifier == "XMF")
        #expect(sourceIndex.version == "2.42.0")
        #expect(!sourceIndex.isRequired)
        #expect(try sourceIndex.originIndex?.origin == .folder(folderURL, version: "2.42.0"))

        let creatures = sourceIndex.entityIndexes.filter { $0.entity == .creature }
        #expect(creatures.contains { $0.name == "Goblin Bailiff" })
        #expect(creatures.allSatisfy { $0.source == "XMF" })

        let books = sourceIndex.entityIndexes.filter { $0.entity == .book }
        #expect(books.map(\.name) == ["Monster Manifest (2025)"])
    }

    @Test
    func `run(_:progress:) imports the lore that is in files of its own`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG", "TH", "XLG", "XMF"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let creatureFluff = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .creatureFluff, name: "Goblin Bailiff", source: "XMF"),
        )
        #expect(creatureFluff.count == 1)

        let conditionFluff = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .conditionFluff, name: "Served", source: "TH"),
        )
        #expect(conditionFluff.count == 1)

        let objectFluff = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .objectFluff, name: "Bailiff's Battering Ram", source: "XLG"),
        )
        #expect(objectFluff.count == 1)

        let hazardFluff = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .hazardFluff, name: "Damp Patch", source: "XLG"),
        )
        #expect(hazardFluff.count == 1)

        let vehicleFluff = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .vehicleFluff, name: "Houseboat", source: "LG"),
        )
        #expect(vehicleFluff.count == 1)
    }

    @Test
    func `run(_:progress:) imports the maps in the text of a book`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let mapIndexes = try modelContext.fetch(FetchDescriptor<MapIndex>())
        #expect(mapIndexes.map(\.title) == ["Map: A Typical Rental Dungeon"])
        #expect(mapIndexes.map(\.identifier) == ["001"])
        #expect(mapIndexes.map(\.chapter) == [0])
        #expect(mapIndexes.map(\.corpusIdentifier) == ["LG"])
        #expect(try mapIndexes.first?.image.grid == Entry.Image.Grid(type: .square, size: 70))

        // The text itself is read for its maps and not kept.
        let book = try #require(modelContext.fetch(EntityIndex.fetchDescriptor(entity: .book)).first)
        #expect(try book.content(as: Book.self).entries.isEmpty)
    }

    @Test
    func `run(_:progress:) imports the maps in the text of an adventure`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["CoSt", "MF"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let mapIndexes = try modelContext.fetch(FetchDescriptor<MapIndex>(sortBy: [.init(\.title)]))
        #expect(mapIndexes.map(\.title) == ["Map 1.1: The Tax Office", "Player Version"])
        #expect(mapIndexes.map(\.identifier) == ["000", nil])
        #expect(mapIndexes.map(\.parentIdentifier) == [nil, "000"])
        #expect(mapIndexes.map(\.isPlayerVersion) == [false, true])
        #expect(mapIndexes.map(\.chapter) == [1, 1])
        #expect(mapIndexes.map(\.corpusIdentifier) == ["CoSt", "CoSt"])
        #expect(mapIndexes.map(\.sourceIndex?.identifier) == ["CoSt", "CoSt"])
        #expect(try mapIndexes.first?.image.grid == Entry.Image.Grid(type: .square, size: 50))

        // The text itself is read for its maps and not kept.
        let adventure = try #require(modelContext.fetch(EntityIndex.fetchDescriptor(entity: .adventure)).first)
        #expect(try adventure.content(as: Adventure.self).entries.isEmpty)
    }

    @Test
    func `run(_:progress:) keeps the tokens of creatures and the cover of a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMF"]), progress: progress())

        let tokenURL = artworkURL.appending(path: "bestiary/tokens/XMF/Goblin Bailiff.webp")
        let coverURL = artworkURL.appending(path: "covers/XMF.webp")
        #expect(try Data(contentsOf: tokenURL) == Data("Goblin Bailiff".utf8))
        #expect(try Data(contentsOf: coverURL) == Data("Monster Manifest".utf8))

        // The origin has no token for the other creatures of the source, which doesn't stop them being imported.
        let otherTokenURL = artworkURL.appending(path: "bestiary/tokens/XMF/Lich Assessor.webp")
        #expect(!FileManager.default.fileExists(atPath: otherTokenURL.filePath))
        let modelContext = ModelContext(modelContainer)
        let lichAssessor = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .creature, name: "Lich Assessor", source: "XMF"),
        )
        #expect(lichAssessor.count == 1)
    }

    @Test
    func `run(_:progress:) keeps the tokens of objects and vehicles`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG"]), progress: progress())

        let objectTokenURL = artworkURL.appending(path: "objects/tokens/LG/Bailiff's Battering Ram.webp")
        let vehicleTokenURL = artworkURL.appending(path: "vehicles/tokens/LG/Houseboat.webp")
        #expect(try Data(contentsOf: objectTokenURL) == Data("Bailiff's Battering Ram".utf8))
        #expect(try Data(contentsOf: vehicleTokenURL) == Data("Houseboat".utf8))
    }

    @Test
    func `run(_:progress:) records the artwork of a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMF"]), progress: progress())

        // Artwork that the origin doesn't have is recorded too, since it is tried again with the next import.
        let modelContext = ModelContext(modelContainer)
        let sourceIndex = try #require(modelContext.fetch(SourceIndex.fetchDescriptorForImported()).first)
        #expect(sourceIndex.artworkPaths.isSuperset(of: Self.images.keys.filter { $0.contains("XMF") }))
        #expect(sourceIndex.artworkPaths.contains("bestiary/tokens/XMF/Lich Assessor.webp"))
    }

    @Test
    func `run(_:progress:) leaves artwork that is already kept`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let tokenURL = artworkURL.appending(path: "bestiary/tokens/XMF/Goblin Bailiff.webp")
        try FileManager.default.createDirectory(
            at: tokenURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        try Data("Goblin".utf8).write(to: tokenURL)

        try await importer().run(Manifest(sources: ["XMF"]), progress: progress())
        #expect(try Data(contentsOf: tokenURL) == Data("Goblin".utf8))
    }

    @Test
    func `run(_:progress:) imports nothing when its artwork can't be kept`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        // A file where the directory of the artwork goes means that nothing can be moved into it.
        try Data().write(to: artworkURL)

        await #expect(throws: CocoaError.self) {
            try await importer().run(Manifest(sources: ["XMF"]), progress: progress())
        }

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(FetchDescriptor<SourceIndex>()).isEmpty)
    }

    @Test
    func `run(_:progress:) imports the sources that a source requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer().run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC"])
        #expect(sourceIndexes.map(\.isRequired) == [true, false])
        #expect(sourceIndexes.map(\.requirements) == [[], ["MF"]])
        #expect(sourceIndexes.allSatisfy { !$0.entityIndexes.isEmpty })
    }

    @Test
    func `run(_:progress:) copies from a required source that is already imported`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["MF"]), progress: progress())

        // The files of the source are gone, so its content can only come from the store.
        try FileManager.default.removeItem(
            at: folderURL.appending(path: "data/bestiary/bestiary-mf.json"),
        )
        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer().run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
        #expect(sourceIndexes.allSatisfy { !$0.entityIndexes.isEmpty })
    }

    @Test
    func `run(_:progress:) imports a required source again when it has an update`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["MF"]), progress: progress())

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer(version: "2.43.0").run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
    }

    @Test
    func `run(_:progress:) imports again the sources that require a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer().run(manifest, progress: progress())

        try await importer(version: "2.43.0").run(Manifest(sources: ["MF"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
        #expect(sourceIndexes.map(\.requirements) == [[], ["MF"]])
        #expect(sourceIndexes.allSatisfy { !$0.entityIndexes.isEmpty })
    }

    @Test
    func `run(_:progress:) keeps whether the sources of an update were required`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer().run(manifest, progress: progress())

        manifest = Manifest(sources: ["MF", "VVC"])
        manifest.isUpdate = true
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer(version: "2.43.0").run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [true, false])
    }

    @Test
    func `run(_:progress:) imports what a source that requires a source requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF", "XMF"], "MF": [], "XMF": []]
        try await importer().run(manifest, progress: progress())

        try await importer(version: "2.43.0").run(Manifest(sources: ["MF"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC", "XMF"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false, true])
    }

    @Test
    func `run(_:progress:) leaves a source that requires a source when the catalog doesn't list it`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["MF"], "MF": []]
        try await importer().run(manifest, progress: progress())

        let mf = Self.sources.filter { $0.identifier == "MF" }
        try await importer(sources: mf, version: "2.43.0").run(Manifest(sources: ["MF"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["MF", "VVC"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.42.0"])
    }

    @Test
    func `run(_:progress:) throws for a parent whose source isn't in the batch`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let error = try await #require(throws: ContentLoaderError.self) {
            try await importer().run(Manifest(sources: ["VVC"]), progress: progress())
        }
        #expect(error.path == "data/bestiary/bestiary-vvc.json")
        #expect((error.underlyingError as? UnresolvedCopiesError)?.sources[.creature] == ["MF"])

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)
    }

    @Test
    func `run(_:progress:) imports the templates that creatures apply`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["TH"]), progress: progress())

        let templates = try ModelContext(modelContainer).fetch(EntityIndex.fetchDescriptor(entity: .creatureTemplate))
        #expect(templates.map(\.name) == ["Damp Elf", "Mouldy Elf"])
    }

    @Test
    func `run(_:progress:) imports the magic items that magic variants make`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG", "TH"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let baseItems = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .baseItem))
        #expect(baseItems.map(\.name) == ["Rolled Newspaper", "Tape Measure"])
        let magicVariants = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .magicVariant))
        #expect(magicVariants.map(\.name) == ["Overdue Weapon"])

        // Only the mundane items that are weapons can be overdue weapons.
        let entityIndex = try #require(modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .item, name: "Overdue Rolled Newspaper", source: "LG"),
        ).first)
        #expect(entityIndex.sourceIndex?.identifier == "LG")
        #expect(try !modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item)).contains {
            $0.name == "Overdue Tape Measure"
        })

        let item = try entityIndex.content(as: Item.self)
        #expect(item.classification?.baseItem == UID("Rolled Newspaper", source: "TH"))
        #expect(item.magicVariant == UID("Overdue Weapon", source: "LG"))
        #expect(item.lootTables == [
            UID("Lost Property Table F", source: "LG"),
            UID("Lost Property Table G", source: "LG"),
        ])
    }

    @Test
    func `run(_:progress:) imports the text that items share`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG", "XTH"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let itemEntry = try #require(modelContext.fetch(EntityIndex.fetchDescriptor(entity: .itemEntry)).first)
        #expect(itemEntry.name == "Overdue Item")
        #expect(itemEntry.sourceIndex?.identifier == "LG")
        #expect(itemEntry.edition == nil)
        #expect(try itemEntry.content(as: ItemEntry.self).entries.count == 1)

        let additions = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .itemTypeAdditionalEntries))
        #expect(additions.map(\.name) == ["Measuring Gear"])
        #expect(additions.map(\.sourceIndex?.identifier) == ["XTH"])
    }

    @Test
    func `run(_:progress:) makes magic items from mundane items imported before`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["TH"]), progress: progress())
        try await importer().run(Manifest(sources: ["LG"]), progress: progress())

        let entityIndexes = try ModelContext(modelContainer).fetch(
            EntityIndex.fetchDescriptor(entity: .item, name: "Overdue Rolled Newspaper", source: "LG"),
        )
        #expect(entityIndexes.count == 1)
    }

    @Test
    func `run(_:progress:) makes magic items from mundane items imported after`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG"]), progress: progress())
        try await importer().run(Manifest(sources: ["TH"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let entityIndex = try #require(modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .item, name: "Overdue Rolled Newspaper", source: "LG"),
        ).first)
        #expect(entityIndex.sourceIndex?.identifier == "LG")

        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["LG", "TH"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
    }

    @Test
    func `run(_:progress:) leaves the sources that require a source read again to make magic items`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["VVC"])
        manifest.requirements = ["VVC": ["LG", "MF"], "LG": [], "MF": []]
        try await importer().run(manifest, progress: progress())

        let imported = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
        let sourceID = try #require(imported.first { $0.identifier == "VVC" }).persistentModelID

        try await importer().run(Manifest(sources: ["TH"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
        #expect(sourceIndexes.first { $0.identifier == "VVC" }?.persistentModelID == sourceID)
        let entityIndexes = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .item, name: "Overdue Rolled Newspaper", source: "LG"),
        )
        #expect(entityIndexes.count == 1)
    }

    @Test
    func `run(_:progress:) makes magic items again when their mundane items have an update`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG", "TH"]), progress: progress())
        try await importer(version: "2.43.0").run(Manifest(sources: ["TH"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let entityIndexes = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .item, name: "Overdue Rolled Newspaper", source: "LG"),
        )
        #expect(entityIndexes.map(\.sourceIndex?.version) == ["2.43.0"])
    }

    @Test
    func `run(_:progress:) leaves magic variants when a source has no mundane items`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG"]), progress: progress())
        try await importer(version: "2.43.0").run(Manifest(sources: ["XMF"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["LG", "XMF"])
        #expect(sourceIndexes.map(\.version) == ["2.42.0", "2.43.0"])
    }

    @Test
    func `run(_:progress:) makes no magic items from mundane items that aren't imported`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["LG"]), progress: progress())

        // The only items are those of the source itself.
        let modelContext = ModelContext(modelContainer)
        let magicVariants = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .magicVariant))
        #expect(magicVariants.map(\.name) == ["Overdue Weapon"])
        let items = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item))
        #expect(items.map(\.name) == ["Bag of Holding Deposit", "Deck of Many Bills"])
    }

    @Test
    func `run(_:progress:) records the kinds of content it can't import`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var xmf = try #require(Self.sources.first { $0.identifier == "XMF" })
        xmf.counts = [.class: 2, .creature: 3]
        try await importer(sources: [xmf]).run(Manifest(sources: ["XMF"]), progress: progress())

        let sourceIndex = try #require(
            ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported()).first,
        )
        #expect(sourceIndex.skippedEntities == [.class])
    }

    @Test
    func `run(_:progress:) completes its progress`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let manager = ProgressManager(totalCount: 1)
        try await importer().run(Manifest(sources: ["XMF"]), progress: manager.subprogress(assigningCount: 1))

        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `run(_:progress:) throws for a source the catalog doesn't list`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let error = await #expect(throws: ImporterError.self) {
            try await importer().run(Manifest(sources: ["XMF", "XVVC"]), progress: progress())
        }
        #expect(error == .unlisted("XVVC"))

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)
    }

    @Test
    func `run(_:progress:) discards what it staged when a file can't be read`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try FileManager.default.removeItem(at: folderURL.appending(path: "data/senses.json"))

        await #expect(throws: ContentLoaderError.self) {
            try await importer().run(Manifest(sources: ["XMF"]), progress: progress())
        }

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).isEmpty)
        #expect(try modelContext.fetch(FetchDescriptor<EntityIndex>()).isEmpty)
    }

    @Test
    func `run(_:progress:) leaves what was imported before when it fails`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["MF"]), progress: progress())

        try FileManager.default.removeItem(at: folderURL.appending(path: "data/senses.json"))
        await #expect(throws: ContentLoaderError.self) {
            try await importer().run(Manifest(sources: ["MF", "XMF"]), progress: progress())
        }

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForStaged()).isEmpty)
        #expect(try modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier) == ["MF"])
    }

    @Test
    func `run(_:progress:) imports nothing when it is cancelled`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let importer = importer()
        let task = Task {
            try await importer.run(Manifest(sources: ["XMF"]), progress: progress())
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
