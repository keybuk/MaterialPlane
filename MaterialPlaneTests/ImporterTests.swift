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
    /// Files of 5etools that hold content for every source, with little in them: the listing of one book and its text,
    /// a mundane item with a magic variant that it can have, and text that items share.
    static let files = [
        "data/actions.json": #"{"action": []}"#,
        "data/adventures.json": #"{"adventure": []}"#,
        "data/bestiary/legendarygroups.json": #"{"legendaryGroup": []}"#,
        "data/book/book-xmm.json": """
        {
            "bookData": [
                {
                    "id": "XMM",
                    "source": "XMM",
                    "data": [
                        {"type": "section", "name": "How to Use a Monster", "entries": ["Every monster is a font."]},
                        {
                            "type": "section",
                            "name": "Monsters A to Z",
                            "entries": [
                                {
                                    "type": "image",
                                    "href": {"type": "internal", "path": "book/XMM/lair.webp"},
                                    "title": "Map: Dragon's Lair",
                                    "imageType": "map",
                                    "id": "001",
                                    "grid": {"type": "square", "size": 70},
                                    "width": 2800,
                                    "height": 2100
                                },
                                {
                                    "type": "gallery",
                                    "images": [
                                        {
                                            "type": "image",
                                            "href": {"type": "internal", "path": "book/XMM/lair-player.webp"},
                                            "title": "Player Version",
                                            "imageType": "mapPlayer",
                                            "mapParent": {"id": "001"},
                                            "width": 2800,
                                            "height": 2100
                                        },
                                        {
                                            "type": "image",
                                            "href": {"type": "internal", "path": "book/XMM/dragon.webp"},
                                            "title": "A dragon, not a map"
                                        }
                                    ]
                                }
                            ]
                        }
                    ]
                }
            ]
        }
        """,
        "data/bestiary/fluff-bestiary-xmm.json": """
        {"monsterFluff": [{"name": "Goblin Warrior", "source": "XMM", "entries": ["Small, spiteful and many."]}]}
        """,
        "data/bestiary/fluff-bestiary-xge.json": """
        {"monsterFluff": [], "_meta": {"dependencies": {"monsterFluff": ["MM"]}}}
        """,
        "data/bestiary/fluff-index.json": #"{"XGE": "fluff-bestiary-xge.json", "XMM": "fluff-bestiary-xmm.json"}"#,
        "data/books.json": """
        {
            "book": [
                {
                    "name": "Monster Manual (2025)",
                    "id": "XMM",
                    "source": "XMM",
                    "group": "core",
                    "published": "2025-02-18",
                    "contents": [{"name": "How to Use a Monster"}, {"name": "Monsters A to Z"}]
                }
            ]
        }
        """,
        "data/conditionsdiseases.json": #"{"condition": [], "disease": [], "status": []}"#,
        "data/decks.json": #"{"deck": [], "card": []}"#,
        "data/fluff-conditionsdiseases.json": """
        {"conditionFluff": [{"name": "Blinded", "source": "XMM", "entries": ["It is dark in here."]}]}
        """,
        "data/fluff-items.json": #"{"itemFluff": []}"#,
        "data/items-base.json": """
        {
            "baseitem": [
                {
                    "name": "Longsword",
                    "source": "PHB",
                    "page": 149,
                    "edition": "classic",
                    "type": "M",
                    "rarity": "none",
                    "weight": 3,
                    "value": 1500,
                    "weaponCategory": "martial",
                    "property": ["V"],
                    "dmg1": "1d8",
                    "dmgType": "S",
                    "dmg2": "1d10",
                    "sword": true,
                    "weapon": true
                }
            ],
            "itemTypeAdditionalEntries": [
                {
                    "name": "Instrument",
                    "source": "XGE",
                    "appliesTo": "INS|PHB",
                    "entries": ["Proficiency with a musical instrument indicates you are familiar with it."]
                }
            ],
            "itemEntry": [
                {
                    "name": "Armor of Resistance",
                    "source": "DMG",
                    "entriesTemplate": ["You have resistance to {{item.resist}} damage while you wear this armor."]
                }
            ]
        }
        """,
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
        "data/magicvariants.json": """
        {
            "magicvariant": [
                {
                    "name": "+1 Weapon",
                    "edition": "classic",
                    "type": "GV|DMG",
                    "requires": [{"weapon": true}],
                    "excludes": {"net": true},
                    "inherits": {
                        "namePrefix": "+1 ",
                        "source": "DMG",
                        "page": 213,
                        "tier": "major",
                        "rarity": "uncommon",
                        "bonusWeapon": "+1",
                        "entries": [
                            "You have a {=bonusWeapon} bonus to attack and damage rolls made with this magic weapon."
                        ],
                        "lootTables": ["Magic Item Table F"]
                    }
                }
            ],
            "linkedLootTables": {"DMG": {"+1 Longsword": ["Magic Item Table G"]}}
        }
        """,
        "data/objects.json": """
        {
            "object": [
                {
                    "name": "The Head",
                    "source": "XMM",
                    "size": ["L"],
                    "objectType": "U",
                    "ac": 17,
                    "hp": 50,
                    "immune": ["poison", "psychic"],
                    "hasToken": true
                }
            ]
        }
        """,
        "data/senses.json": #"{"sense": []}"#,
        "data/skills.json": #"{"skill": []}"#,
        "data/spells/fluff-index.json": "{}",
        "data/spells/index.json": "{}",
        "data/trapshazards.json": #"{"trap": [], "hazard": []}"#,
        "data/variantrules.json": #"{"variantrule": []}"#,
        "data/vehicles.json": """
        {
            "vehicle": [
                {
                    "name": "Astral Skiff",
                    "source": "XMM",
                    "vehicleType": "SHIP",
                    "size": "H",
                    "dimensions": ["30 ft.", "10 ft."],
                    "terrain": ["air"],
                    "capCrew": 3,
                    "capPassenger": 12,
                    "pace": 15,
                    "hasToken": true
                }
            ],
            "vehicleUpgrade": []
        }
        """,
    ]

    static let dmg = Source(name: "Dungeon Master's Guide (2014)", identifier: "DMG", kind: .book(.core))
    static let mm = Source(name: "Monster Manual (2014)", identifier: "MM", kind: .book(.core))
    static let mp = Source(name: "Material Plane", identifier: "$MP", kind: .other)
    static let phb = Source(name: "Player's Handbook (2014)", identifier: "PHB", kind: .book(.core))
    static let xge = Source(name: "Xanathar's Guide to Everything", identifier: "XGE", kind: .book(.supplement))
    static let xmm = Source(
        name: "Monster Manual (2025)",
        identifier: "XMM",
        kind: .book(.core),
        cover: .path("covers/XMM.webp"),
    )

    /// Images of 5etools, by path from the root of the images: the tokens of one creature, one object and one vehicle,
    /// and the cover of one book.
    private static let images = [
        "bestiary/tokens/XMM/Goblin Warrior.webp": "Goblin Warrior",
        "covers/XMM.webp": "Monster Manual",
        "objects/tokens/XMM/The Head.webp": "The Head",
        "vehicles/tokens/XMM/Astral Skiff.webp": "Astral Skiff",
    ]

    /// Write the data of a folder: the bestiary of the preview content, and little of any other kind.
    /// - Parameter folderURL: URL of the folder to write.
    /// - Throws: An error if the folder can't be written.
    static func writeData(to folderURL: URL) throws {
        let fileManager = FileManager.default
        let dataURL = folderURL.appending(path: "data", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: dataURL, withIntermediateDirectories: true)
        try fileManager.copyItem(
            at: URL.previewContent.appending(path: "data/bestiary", directoryHint: .isDirectory),
            to: folderURL.appending(path: "data/bestiary", directoryHint: .isDirectory),
        )
        try fileManager.createDirectory(
            at: folderURL.appending(path: "data/spells", directoryHint: .isDirectory),
            withIntermediateDirectories: true,
        )
        try fileManager.createDirectory(
            at: dataURL.appending(path: "book", directoryHint: .isDirectory),
            withIntermediateDirectories: true,
        )
        for (path, json) in Self.files {
            try Data(json.utf8).write(to: folderURL.appending(path: path, directoryHint: .notDirectory))
        }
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
        sources: [Source] = [Self.dmg, Self.mm, Self.mp, Self.phb, Self.xge, Self.xmm],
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

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer().run(manifest, progress: progress())

        let batch = try await importer().batchManifest(for: Manifest(sources: ["MM"]), progress: progress())
        #expect(batch.sources == ["$MP", "MM"])
        #expect(batch.requirements["$MP"] == ["MM"])
    }

    @Test
    func `batchManifest(for:progress:) imports nothing`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let batch = try await importer().batchManifest(for: Manifest(sources: ["MM"]), progress: progress())
        #expect(batch.sources == ["MM"])
        #expect(try ModelContext(modelContainer).fetch(FetchDescriptor<SourceIndex>()).isEmpty)
    }

    @Test
    func `manifest(for:progress:) reads what a source requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let manifest = try await importer().manifest(for: ["$MP"], progress: progress())
        #expect(manifest.sources == ["$MP"])
        #expect(manifest.requirements == ["$MP": ["MM"], "MM": []])
    }

    @Test
    func `manifest(for:progress:) makes a manifest that imports a source with what it requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let importer = importer()
        let manifest = try await importer.manifest(for: ["$MP"], progress: progress())
        try await importer.run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM"])
        #expect(sourceIndexes.map(\.isRequired) == [false, true])
    }

    @Test
    func `manifest(for:progress:) makes a manifest that imports a source with what its lore requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let manifest = try await importer().manifest(for: ["XGE"], progress: progress())
        #expect(manifest.requirements == ["XGE": ["MM"], "MM": []])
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
        #expect(try sourceIndex.originIndex?.origin == .folder(folderURL, version: "2.42.0"))

        let creatures = sourceIndex.entityIndexes.filter { $0.entity == .creature }
        #expect(creatures.contains { $0.name == "Goblin Warrior" })
        #expect(creatures.allSatisfy { $0.source == "XMM" })

        let books = sourceIndex.entityIndexes.filter { $0.entity == .book }
        #expect(books.map(\.name) == ["Monster Manual (2025)"])
    }

    @Test
    func `run(_:progress:) imports the lore that is in files of its own`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMM"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let creatureFluff = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .creatureFluff, name: "Goblin Warrior", source: "XMM"),
        )
        #expect(creatureFluff.count == 1)

        let conditionFluff = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .conditionFluff, name: "Blinded", source: "XMM"),
        )
        #expect(conditionFluff.count == 1)
    }

    @Test
    func `run(_:progress:) imports the maps in the text of a book`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMM"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let mapIndexes = try modelContext.fetch(FetchDescriptor<MapIndex>(sortBy: [.init(\.title)]))
        #expect(mapIndexes.map(\.title) == ["Map: Dragon's Lair", "Player Version"])
        #expect(mapIndexes.map(\.identifier) == ["001", nil])
        #expect(mapIndexes.map(\.parentIdentifier) == [nil, "001"])
        #expect(mapIndexes.map(\.isPlayerVersion) == [false, true])
        #expect(mapIndexes.map(\.chapter) == [1, 1])
        #expect(mapIndexes.map(\.corpusIdentifier) == ["XMM", "XMM"])
        #expect(mapIndexes.map(\.sourceIndex?.identifier) == ["XMM", "XMM"])
        #expect(try mapIndexes.first?.image.grid == Entry.Image.Grid(type: .square, size: 70))

        // The text itself is read for its maps and not kept.
        let book = try #require(modelContext.fetch(EntityIndex.fetchDescriptor(entity: .book)).first)
        #expect(try book.content(as: Book.self).entries.isEmpty)
    }

    @Test
    func `run(_:progress:) keeps the tokens of creatures and the cover of a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMM"]), progress: progress())

        let tokenURL = artworkURL.appending(path: "bestiary/tokens/XMM/Goblin Warrior.webp")
        let coverURL = artworkURL.appending(path: "covers/XMM.webp")
        #expect(try Data(contentsOf: tokenURL) == Data("Goblin Warrior".utf8))
        #expect(try Data(contentsOf: coverURL) == Data("Monster Manual".utf8))

        // The origin has no token for the other creatures of the source, which doesn't stop them being imported.
        let otherTokenURL = artworkURL.appending(path: "bestiary/tokens/XMM/Goblin Boss.webp")
        #expect(!FileManager.default.fileExists(atPath: otherTokenURL.filePath))
        let modelContext = ModelContext(modelContainer)
        let goblinBoss = try modelContext.fetch(
            EntityIndex.fetchDescriptor(entity: .creature, name: "Goblin Boss", source: "XMM"),
        )
        #expect(goblinBoss.count == 1)
    }

    @Test
    func `run(_:progress:) keeps the tokens of objects and vehicles`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMM"]), progress: progress())

        let objectTokenURL = artworkURL.appending(path: "objects/tokens/XMM/The Head.webp")
        let vehicleTokenURL = artworkURL.appending(path: "vehicles/tokens/XMM/Astral Skiff.webp")
        #expect(try Data(contentsOf: objectTokenURL) == Data("The Head".utf8))
        #expect(try Data(contentsOf: vehicleTokenURL) == Data("Astral Skiff".utf8))
    }

    @Test
    func `run(_:progress:) records the artwork of a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["XMM"]), progress: progress())

        // Artwork that the origin doesn't have is recorded too, since it is tried again with the next import.
        let modelContext = ModelContext(modelContainer)
        let sourceIndex = try #require(modelContext.fetch(SourceIndex.fetchDescriptorForImported()).first)
        #expect(sourceIndex.artworkPaths.isSuperset(of: Self.images.keys))
        #expect(sourceIndex.artworkPaths.contains("bestiary/tokens/XMM/Goblin Boss.webp"))
    }

    @Test
    func `run(_:progress:) leaves artwork that is already kept`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let tokenURL = artworkURL.appending(path: "bestiary/tokens/XMM/Goblin Warrior.webp")
        try FileManager.default.createDirectory(
            at: tokenURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        try Data("Goblin".utf8).write(to: tokenURL)

        try await importer().run(Manifest(sources: ["XMM"]), progress: progress())
        #expect(try Data(contentsOf: tokenURL) == Data("Goblin".utf8))
    }

    @Test
    func `run(_:progress:) imports nothing when its artwork can't be kept`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        // A file where the directory of the artwork goes means that nothing can be moved into it.
        try Data().write(to: artworkURL)

        await #expect(throws: CocoaError.self) {
            try await importer().run(Manifest(sources: ["XMM"]), progress: progress())
        }

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(FetchDescriptor<SourceIndex>()).isEmpty)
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
            at: folderURL.appending(path: "data/bestiary/bestiary-mm.json"),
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
    func `run(_:progress:) imports again the sources that require a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer().run(manifest, progress: progress())

        try await importer(version: "2.43.0").run(Manifest(sources: ["MM"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
        #expect(sourceIndexes.map(\.requirements) == [["MM"], []])
        #expect(sourceIndexes.allSatisfy { !$0.entityIndexes.isEmpty })
    }

    @Test
    func `run(_:progress:) keeps whether the sources of an update were required`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer().run(manifest, progress: progress())

        manifest = Manifest(sources: ["$MP", "MM"])
        manifest.isUpdate = true
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer(version: "2.43.0").run(manifest, progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [false, true])
    }

    @Test
    func `run(_:progress:) imports what a source that requires a source requires`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM", "XMM"], "MM": [], "XMM": []]
        try await importer().run(manifest, progress: progress())

        try await importer(version: "2.43.0").run(Manifest(sources: ["MM"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM", "XMM"])
        #expect(sourceIndexes.map(\.version) == ["2.43.0", "2.43.0", "2.43.0"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false, true])
    }

    @Test
    func `run(_:progress:) leaves a source that requires a source when the catalog doesn't list it`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["MM"], "MM": []]
        try await importer().run(manifest, progress: progress())

        try await importer(sources: [Self.mm], version: "2.43.0").run(Manifest(sources: ["MM"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["$MP", "MM"])
        #expect(sourceIndexes.map(\.version) == ["2.42.0", "2.43.0"])
    }

    @Test
    func `run(_:progress:) throws for a parent whose source isn't in the batch`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let error = try await #require(throws: ContentLoaderError.self) {
            try await importer().run(Manifest(sources: ["$MP"]), progress: progress())
        }
        #expect(error.path == "data/bestiary/bestiary-$mp.json")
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
    func `run(_:progress:) imports the magic items that magic variants make`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["DMG", "PHB"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .baseItem)).map(\.name) == ["Longsword"])
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .magicVariant)).map(\.name) == ["+1 Weapon"])

        let entityIndex = try #require(modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item)).first)
        #expect(entityIndex.name == "+1 Longsword")
        #expect(entityIndex.source == "DMG")
        #expect(entityIndex.sourceIndex?.identifier == "DMG")

        let item = try entityIndex.content(as: Item.self)
        #expect(item.classification?.baseItem == UID("Longsword", source: "PHB"))
        #expect(item.magicVariant == UID("+1 Weapon", source: "DMG"))
        #expect(item.lootTables == [
            UID("Magic Item Table F", source: "DMG"),
            UID("Magic Item Table G", source: "DMG"),
        ])
    }

    @Test
    func `run(_:progress:) imports the text that items share`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["DMG", "XGE"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let itemEntry = try #require(modelContext.fetch(EntityIndex.fetchDescriptor(entity: .itemEntry)).first)
        #expect(itemEntry.name == "Armor of Resistance")
        #expect(itemEntry.sourceIndex?.identifier == "DMG")
        #expect(itemEntry.edition == nil)
        #expect(try itemEntry.content(as: ItemEntry.self).entries.count == 1)

        let additions = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .itemTypeAdditionalEntries))
        #expect(additions.map(\.name) == ["Instrument"])
        #expect(additions.map(\.sourceIndex?.identifier) == ["XGE"])
    }

    @Test
    func `run(_:progress:) makes magic items from mundane items imported before`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["PHB"]), progress: progress())
        try await importer().run(Manifest(sources: ["DMG"]), progress: progress())

        let entityIndexes = try ModelContext(modelContainer).fetch(EntityIndex.fetchDescriptor(entity: .item))
        #expect(entityIndexes.map(\.name) == ["+1 Longsword"])
    }

    @Test
    func `run(_:progress:) makes magic items from mundane items imported after`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["DMG"]), progress: progress())
        try await importer().run(Manifest(sources: ["PHB"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let entityIndex = try #require(modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item)).first)
        #expect(entityIndex.name == "+1 Longsword")
        #expect(entityIndex.sourceIndex?.identifier == "DMG")

        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["DMG", "PHB"])
        #expect(sourceIndexes.map(\.isRequired) == [false, false])
    }

    @Test
    func `run(_:progress:) leaves the sources that require a source read again to make magic items`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var manifest = Manifest(sources: ["$MP"])
        manifest.requirements = ["$MP": ["DMG", "MM"], "DMG": [], "MM": []]
        try await importer().run(manifest, progress: progress())

        let imported = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
        let sourceID = try #require(imported.first { $0.identifier == "$MP" }).persistentModelID

        try await importer().run(Manifest(sources: ["PHB"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
        #expect(sourceIndexes.first { $0.identifier == "$MP" }?.persistentModelID == sourceID)
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item)).map(\.name) == ["+1 Longsword"])
    }

    @Test
    func `run(_:progress:) makes magic items again when their mundane items have an update`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["DMG", "PHB"]), progress: progress())
        try await importer(version: "2.43.0").run(Manifest(sources: ["PHB"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        let entityIndexes = try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item))
        #expect(entityIndexes.map(\.name) == ["+1 Longsword"])
        #expect(entityIndexes.map(\.sourceIndex?.version) == ["2.43.0"])
    }

    @Test
    func `run(_:progress:) leaves magic variants when a source has no mundane items`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["DMG"]), progress: progress())
        try await importer(version: "2.43.0").run(Manifest(sources: ["XMM"]), progress: progress())

        let sourceIndexes = try ModelContext(modelContainer).fetch(SourceIndex.fetchDescriptorForImported())
            .sorted { $0.identifier < $1.identifier }
        #expect(sourceIndexes.map(\.identifier) == ["DMG", "XMM"])
        #expect(sourceIndexes.map(\.version) == ["2.42.0", "2.43.0"])
    }

    @Test
    func `run(_:progress:) makes no magic items from mundane items that aren't imported`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }

        try await importer().run(Manifest(sources: ["DMG"]), progress: progress())

        let modelContext = ModelContext(modelContainer)
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .magicVariant)).map(\.name) == ["+1 Weapon"])
        #expect(try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item)).isEmpty)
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
