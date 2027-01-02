//
//  ContentLoaderTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct ContentLoaderTests {
    /// Editions of the sources of the preview content.
    private static let editions = Catalog.preview.editions

    /// Indexes of a small 5etools folder, by path.
    private static let indexes = [
        "data/adventures.json": """
        {"adventure": [
            {"name": "Lost Deposit of Fenderwell", "id": "LDoF", "source": "LDoF", "group": "supplement",
             "published": "2014-07-15", "storyline": "Starter Flat", "level": {"start": 1, "end": 5}, "contents": []}
        ]}
        """,
        "data/books.json": """
        {"book": [
            {"name": "Monster Manifest (2025)", "id": "XMF", "source": "XMF", "group": "core",
             "published": "2025-02-18", "contents": []}
        ]}
        """,
        "data/changelog.json": """
        [{"ver": "2.42.0", "title": "Emplaced", "date": "2026-12-05", "txt": "- Added content"}]
        """,
        "search/index.json": """
        {
            "x": [
                {"id": 0, "c": 1, "u": "goblin%20bailiff%20boss_xmf", "p": 143, "s": 0, "h": 1,
                 "n": "Goblin Bailiff Boss"}
            ],
            "m": {"s": {"XMF": 0}}
        }
        """,
    ]

    /// Cache of its own for each test, so that tests don't share fetched files.
    private let cache = Cache(
        directory: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory),
        urlSession: StubURLProtocol.urlSession(),
    )

    /// Returns progress for a load whose progress isn't being tested.
    /// - Returns: Progress of a manager that nothing watches.
    private func progress() -> Subprogress {
        ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
    }

    /// Returns the configuration that the creatures of the preview content are decoded with.
    /// - Parameter loader: Loader to read the templates with.
    /// - Returns: Configuration holding the templates that creatures apply.
    /// - Throws: An error if the templates can't be loaded.
    private func configuration(loader: ContentLoader) async throws -> Bestiary.DecodingConfiguration {
        let templates = try await loader.load(
            CreatureTemplates.self,
            sources: ["TH"],
            editions: Self.editions,
            progress: progress(),
        )
        var configuration = Bestiary.emptyConfiguration(editions: Self.editions)
        configuration.creatures.templates = Dictionary(
            uniqueKeysWithValues: templates.flatMap(\.templates).map { ($0.uid, $0) },
        )
        return configuration
    }

    /// Answer the requests for a file of a site with the file of the preview content.
    /// - Parameters:
    ///   - path: Path of the file from the root of the origin.
    ///   - siteURL: Address of the site.
    /// - Returns: URL that is answered.
    /// - Throws: An error if the file can't be read.
    private func stub(_ path: String, of siteURL: URL) throws -> URL {
        let url = siteURL.appending(path: path, directoryHint: .notDirectory)
        try StubURLProtocol.stub(url, .init(body: Data(contentsOf: URL.previewContent.appending(path: path))))
        return url
    }

    /// Write indexes to a new folder.
    /// - Parameter indexes: Indexes to write, by path.
    /// - Returns: URL of the folder, for the test to remove.
    /// - Throws: An error if the folder can't be written.
    private func folder(of indexes: [String: String]) throws -> URL {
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

    @Test
    func `catalog(progress:) returns the sources and version of the origin`() async throws {
        let folderURL = try folder(of: Self.indexes)
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        let catalog = try await loader.catalog(progress: progress())
        #expect(catalog.origin == .folder(folderURL, version: "2.42.0"))
        #expect(catalog.sources.map(\.identifier) == ["XMF", "LDoF"])
        #expect(catalog.sources.first?.counts == [.creature: 1])
        #expect(catalog.version == "2.42.0")
    }

    @Test
    func `catalog(progress:) throws for an index that can't be read`() async throws {
        let folderURL = try folder(of: Self.indexes.filter { $0.key != SearchIndex.jsonPath })
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.catalog(progress: progress())
        }
        #expect(error.path == SearchIndex.jsonPath)
    }

    @Test
    func `catalog(progress:) completes its progress`() async throws {
        let folderURL = try folder(of: Self.indexes)
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        let manager = ProgressManager(totalCount: 1)
        _ = try await loader.catalog(progress: manager.subprogress(assigningCount: 1))
        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `version(progress:) returns the version of the latest release`() async throws {
        let folderURL = try folder(of: Self.indexes.filter { $0.key == Changelog.jsonPath })
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        #expect(try await loader.version(progress: progress()) == "2.42.0")
    }

    @Test
    func `version(progress:) throws for a changelog that can't be read`() async throws {
        let folderURL = try folder(of: [:])
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.version(progress: progress())
        }
        #expect(error.path == Changelog.jsonPath)
    }

    @Test
    func `imageFile(for:progress:) returns the image of a folder where it is`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let fileURL = try await loader.imageFile(
            for: .path("bestiary/tokens/XMF/Goblin Bailiff.webp"),
            progress: progress(),
        )
        #expect(fileURL == URL.previewContent.appending(path: "img", directoryHint: .isDirectory)
            .appending(path: "bestiary/tokens/XMF/Goblin Bailiff.webp", directoryHint: .notDirectory))
    }

    @Test
    func `imageFile(for:progress:) throws when the task is cancelled`() async {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
            return try await loader.imageFile(for: .path("covers/XMF.webp"), progress: progress)
        }

        await #expect(throws: CancellationError.self) {
            try await task.value
        }
    }

    @Test
    func `imageFile(for:progress:) fetches the image of a site`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: "img/covers/XMF.webp", directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(body: Data("Cover".utf8)))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let fileURL = try await loader.imageFile(for: .path("covers/XMF.webp"), progress: progress())
        #expect(try Data(contentsOf: fileURL) == Data("Cover".utf8))
        #expect(fileURL.lastPathComponent == "XMF.webp")
    }

    @Test
    func `imageFile(for:progress:) fetches an image by its URL`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/art/Cover.webp"))
        StubURLProtocol.stub(url, .init(body: Data("Cover".utf8)))
        let loader = ContentLoader(origin: .homebrewFile(URL.previewContent), cache: cache)

        let fileURL = try await loader.imageFile(for: .url(url), progress: progress())
        #expect(try Data(contentsOf: fileURL) == Data("Cover".utf8))
    }

    @Test
    func `imageFile(for:progress:) throws for an origin that has no images`() async throws {
        let loader = ContentLoader(origin: .homebrewFile(URL.previewContent), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.imageFile(for: .path("covers/XMF.webp"), progress: progress())
        }
        #expect(error.path == "covers/XMF.webp")
    }

    @Test
    func `imageFile(for:progress:) throws for an image that can't be fetched`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: "img/covers/XMF.webp", directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(statusCode: 404))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.imageFile(for: .path("covers/XMF.webp"), progress: progress())
        }
        #expect(error.path == "covers/XMF.webp")
        #expect(error.underlyingError as? Cache.FetchError == .unexpectedStatus(404))
    }

    @Test
    func `load(_:at:configuration:progress:) returns a file decoded with other content`() async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let book = try EntityIndexTests.book()
        let path = Books.entriesPath(for: book)
        let fileURL = folderURL.appending(path: path, directoryHint: .notDirectory)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        let json = """
        {"bookData": [{"id": "XMF", "source": "XMF", "data": ["Every tenant is a font of complaints."]}]}
        """
        try Data(json.utf8).write(to: fileURL)
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        let books = try await loader.load(Books.self, at: path, configuration: [book], progress: progress())
        #expect(books.books.map(\.name) == ["Monster Manifest (2025)"])
        #expect(books.books.first?.entries == [.string("Every tenant is a font of complaints.")])
    }

    @Test
    func `load(_:at:configuration:progress:) throws for a file that can't be read`() async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)
        let book = try EntityIndexTests.book()
        let path = Books.entriesPath(for: book)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.load(Books.self, at: path, configuration: [book], progress: progress())
        }
        #expect(error.path == path)
    }

    @Test
    func `load(_:sources:editions:progress:) returns one file for every source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.load(
            CreatureTemplates.self,
            sources: ["TH"],
            editions: Self.editions,
            progress: progress(),
        )
        #expect(containers.count == 1)
        #expect(containers.first?.templates.map(\.name) == ["Damp Elf", "Mouldy Elf"])
    }

    @Test
    func `load(_:sources:editions:progress:) returns one file for every source whole`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.load(
            CreatureTemplates.self,
            sources: ["XMF"],
            editions: Self.editions,
            progress: progress(),
        )
        #expect(containers.first?.templates.map(\.source) == ["TH", "TH"])
    }

    @Test
    func `load(_:sources:editions:progress:) returns the files of every collection`() async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folderURL) }
        try ImporterTests.writeData(to: folderURL)
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        // The lore about conditions is in a file of its own, which decodes to the container too.
        let containers = try await loader.load(
            ConditionsAndDiseases.self,
            sources: ["TH"],
            editions: Self.editions,
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].conditionFluff.isEmpty)
        #expect(containers[1].conditionFluff.map(\.name) == ["Served"])
    }

    @Test
    func `load(_:sources:editions:progress:) fetches the files of a site once`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = try stub("data/bestiary/template.json", of: siteURL)
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let containers = try await loader.load(
            CreatureTemplates.self,
            sources: ["TH"],
            editions: Self.editions,
            progress: progress(),
        )
        let secondContainers = try await loader.load(
            CreatureTemplates.self,
            sources: ["TH"],
            editions: Self.editions,
            progress: progress(),
        )
        #expect(containers.first?.templates.map(\.name) == ["Damp Elf", "Mouldy Elf"])
        #expect(secondContainers == containers)
        #expect(StubURLProtocol.requests(for: url).count == 1)
    }

    @Test
    func `load(_:sources:editions:progress:) throws for a file that can't be fetched`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: "data/bestiary/template.json", directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(statusCode: 404))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.load(
                CreatureTemplates.self,
                sources: ["TH"],
                editions: Self.editions,
                progress: progress(),
            )
        }
        #expect(error.path == "data/bestiary/template.json")
        #expect(error.underlyingError as? Cache.FetchError == .unexpectedStatus(404))
    }

    @Test
    func `load(_:sources:editions:progress:) throws for a file that can't be decoded`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: "data/bestiary/template.json", directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(body: Data("[]".utf8)))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.load(
                CreatureTemplates.self,
                sources: ["TH"],
                editions: Self.editions,
                progress: progress(),
            )
        }
        #expect(error.path == "data/bestiary/template.json")
        #expect(error.underlyingError is DecodingError)
    }

    @Test
    func `load(_:sources:editions:progress:) throws for an origin that has no other files`() async {
        let fileURL = URL.previewContent.appending(path: "data/bestiary/template.json")
        let loader = ContentLoader(origin: .homebrewFile(fileURL), cache: cache)

        await #expect(throws: ContentLoaderError.self) {
            try await loader.load(
                CreatureTemplates.self,
                sources: ["TH"],
                editions: Self.editions,
                progress: progress(),
            )
        }
    }

    @Test
    func `load(_:sources:editions:progress:) completes its progress`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manager = ProgressManager(totalCount: 1)
        _ = try await loader.load(
            CreatureTemplates.self,
            sources: ["TH"],
            editions: Self.editions,
            progress: manager.subprogress(assigningCount: 1),
        )
        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) returns the file of each source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        // The files of creatures come first, followed by those of their lore.
        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["MF", "XMF"],
            configuration: Bestiary.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 4)
        #expect(containers[0].creatures.contains { $0.name == "Goblin Bailiff" && $0.source == "MF" })
        #expect(containers[1].creatures.contains { $0.name == "Goblin Bailiff" && $0.source == "XMF" })
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) gives content the edition of its source`(
    ) async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        // The goblin of the Monster Manifest (2014) has been reprinted, so only its source could make it modern.
        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["MF"],
            configuration: Bestiary.emptyConfiguration(editions: ["MF": .modern]),
            progress: progress(),
        )
        let goblin = try #require(containers.first?.creatures.first { $0.name == "Goblin Bailiff" })
        #expect(goblin.edition == .modern)
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) leaves out a source that has no file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["XMF", "XTH"],
            configuration: Bestiary.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].creatures.contains { $0.name == "Goblin Bailiff" })
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) returns the files of every collection`(
    ) async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        // The lore about creatures is in a file of its own for each source, found by an index of its own.
        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["XMF"],
            configuration: Bestiary.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].creatures.contains { $0.name == "Goblin Bailiff" })
        let fluff = try #require(containers[1].fluff.first { $0.name == "Goblin Bailiff" })
        #expect(!fluff.entries.isEmpty)
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) takes parents from another file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["MF", "VVC"],
            configuration: configuration(loader: loader),
            progress: progress(),
        )
        try #require(containers.count == 3)
        #expect(containers[0].creatures.contains { $0.name == "Conveyancer" })
        #expect(containers[1].creatures.map(\.name) == ["Gary", "Beholden Debt Collector"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) takes parents from the configuration`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        var configuration = try await configuration(loader: loader)
        try #require(Bestiary.previews["MF"]).addParents(to: &configuration)

        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["VVC"],
            configuration: configuration,
            progress: progress(),
        )
        try #require(containers.count == 1)
        #expect(containers[0].creatures.map(\.name) == ["Gary", "Beholden Debt Collector"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) resolves every kind in a file`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let json = """
        {
            "item": [
                { "name": "Crystal Paperweight", "source": "TH" }
            ],
            "itemGroup": [
                { "name": "Arcane Filofax", "source": "TH" },
                { "name": "Fancy Filofax", "source": "LG", "_copy": { "name": "Arcane Filofax", "source": "TH" } }
            ]
        }
        """
        StubURLProtocol.stub(
            siteURL.appending(path: "data/items.json", directoryHint: .notDirectory),
            .init(body: Data(json.utf8)),
        )
        StubURLProtocol.stub(
            siteURL.appending(path: "data/fluff-items.json", directoryHint: .notDirectory),
            .init(body: Data(#"{"itemFluff": []}"#.utf8)),
        )
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let containers = try await loader.loadResolvingCopies(
            Items.self,
            sources: ["LG"],
            configuration: Items.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].items.map(\.name) == ["Crystal Paperweight"])
        #expect(containers[0].groups.map(\.name) == ["Arcane Filofax", "Fancy Filofax"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) throws for a parent it isn't given`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.loadResolvingCopies(
                Bestiary.self,
                sources: ["VVC"],
                configuration: configuration(loader: loader),
                progress: progress(),
            )
        }
        #expect(error.path == "data/bestiary/bestiary-vvc.json")
        #expect((error.underlyingError as? UnresolvedCopiesError)?.sources[.creature] == ["MF"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) throws for a template it isn't given`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.loadResolvingCopies(
                Bestiary.self,
                sources: ["MF", "VVC"],
                configuration: Bestiary.emptyConfiguration(editions: Self.editions),
                progress: progress(),
            )
        }
        #expect(error.path == "data/bestiary/bestiary-vvc.json")
        #expect(error.underlyingError is UnresolvedCopiesError)
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) completes its progress`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manager = ProgressManager(totalCount: 1)
        _ = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["MF", "VVC"],
            configuration: configuration(loader: loader),
            progress: manager.subprogress(assigningCount: 1),
        )
        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `metadata(at:sources:progress:) returns the metadata of the file of each source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let metadata = try await loader.metadata(
            at: Bestiary.location,
            sources: ["MF", "VVC"],
            progress: progress(),
        )
        #expect(metadata.keys.sorted() == ["VVC"])
        #expect(metadata["VVC"]?.dependencies == [.creature: ["MF"]])
    }

    @Test
    func `metadata(at:sources:progress:) leaves out a source that has no file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let metadata = try await loader.metadata(at: Bestiary.location, sources: ["TH"], progress: progress())
        #expect(metadata.isEmpty)
    }

    @Test
    func `metadata(at:sources:progress:) returns nothing for one file of every source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let metadata = try await loader.metadata(
            at: CreatureTemplates.location,
            sources: ["TH"],
            progress: progress(),
        )
        #expect(metadata.isEmpty)
    }

    @Test
    func `metadata(at:sources:progress:) completes its progress`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manager = ProgressManager(totalCount: 1)
        _ = try await loader.metadata(
            at: Bestiary.location,
            sources: ["MF", "VVC"],
            progress: manager.subprogress(assigningCount: 1),
        )
        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `errorDescription names the file and gives the reason`() throws {
        let underlyingError = Cache.FetchError.unexpectedStatus(404)
        let error = ContentLoaderError(path: "data/books.json", underlyingError: underlyingError)
        let errorDescription = try #require(error.errorDescription)
        #expect(errorDescription.contains("data/books.json"))
        #expect(errorDescription.contains(underlyingError.localizedDescription))
        #expect(error.localizedDescription == errorDescription)
    }
}
