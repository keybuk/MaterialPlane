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
            {"name": "Lost Mine of Phandelver", "id": "LMoP", "source": "LMoP", "group": "supplement",
             "published": "2014-07-15", "storyline": "Starter Set", "level": {"start": 1, "end": 5}, "contents": []}
        ]}
        """,
        "data/books.json": """
        {"book": [
            {"name": "Monster Manual (2025)", "id": "XMM", "source": "XMM", "group": "core",
             "published": "2025-02-18", "contents": []}
        ]}
        """,
        "data/changelog.json": """
        [{"ver": "2.42.0", "title": "Emplaced", "date": "2026-12-05", "txt": "- Added content"}]
        """,
        "search/index.json": """
        {
            "x": [{"id": 0, "c": 1, "u": "goblin%20boss_xmm", "p": 143, "s": 0, "h": 1, "n": "Goblin Boss"}],
            "m": {"s": {"XMM": 0}}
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
            sources: ["PHB"],
            editions: Self.editions,
            progress: progress(),
        )
        let drow = try #require(templates.first?.templates.first)
        var configuration = Bestiary.emptyConfiguration(editions: Self.editions)
        configuration.creatures.templates = [drow.uid: drow]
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
        #expect(catalog.sources.map(\.identifier) == ["XMM", "LMoP"])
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
            for: .path("bestiary/tokens/XMM/Goblin Warrior.webp"),
            progress: progress(),
        )
        #expect(fileURL == URL.previewContent.appending(path: "img", directoryHint: .isDirectory)
            .appending(path: "bestiary/tokens/XMM/Goblin Warrior.webp", directoryHint: .notDirectory))
    }

    @Test
    func `imageFile(for:progress:) throws when the task is cancelled`() async {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
            return try await loader.imageFile(for: .path("covers/XMM.webp"), progress: progress)
        }

        await #expect(throws: CancellationError.self) {
            try await task.value
        }
    }

    @Test
    func `imageFile(for:progress:) fetches the image of a site`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: "img/covers/XMM.webp", directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(body: Data("Cover".utf8)))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let fileURL = try await loader.imageFile(for: .path("covers/XMM.webp"), progress: progress())
        #expect(try Data(contentsOf: fileURL) == Data("Cover".utf8))
        #expect(fileURL.lastPathComponent == "XMM.webp")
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
            try await loader.imageFile(for: .path("covers/XMM.webp"), progress: progress())
        }
        #expect(error.path == "covers/XMM.webp")
    }

    @Test
    func `imageFile(for:progress:) throws for an image that can't be fetched`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: "img/covers/XMM.webp", directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(statusCode: 404))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.imageFile(for: .path("covers/XMM.webp"), progress: progress())
        }
        #expect(error.path == "covers/XMM.webp")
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
        {"bookData": [{"id": "XMM", "source": "XMM", "data": ["Every monster is a font of adventure."]}]}
        """
        try Data(json.utf8).write(to: fileURL)
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        let books = try await loader.load(Books.self, at: path, configuration: [book], progress: progress())
        #expect(books.books.map(\.name) == ["Monster Manual (2025)"])
        #expect(books.books.first?.entries == [.string("Every monster is a font of adventure.")])
    }

    @Test
    func `load(_:at:configuration:progress:) throws for a file that can't be read`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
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
            sources: ["PHB"],
            editions: Self.editions,
            progress: progress(),
        )
        #expect(containers.count == 1)
        #expect(containers.first?.templates.map(\.name) == ["Drow"])
    }

    @Test
    func `load(_:sources:editions:progress:) returns one file for every source whole`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.load(
            CreatureTemplates.self,
            sources: ["XMM"],
            editions: Self.editions,
            progress: progress(),
        )
        #expect(containers.first?.templates.map(\.source) == ["PHB"])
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
            sources: ["XMM"],
            editions: Self.editions,
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].conditionFluff.isEmpty)
        #expect(containers[1].conditionFluff.map(\.name) == ["Blinded"])
    }

    @Test
    func `load(_:sources:editions:progress:) fetches the files of a site once`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = try stub("data/bestiary/template.json", of: siteURL)
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let containers = try await loader.load(
            CreatureTemplates.self,
            sources: ["PHB"],
            editions: Self.editions,
            progress: progress(),
        )
        let secondContainers = try await loader.load(
            CreatureTemplates.self,
            sources: ["PHB"],
            editions: Self.editions,
            progress: progress(),
        )
        #expect(containers.first?.templates.map(\.name) == ["Drow"])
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
                sources: ["PHB"],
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
                sources: ["PHB"],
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
                sources: ["PHB"],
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
            sources: ["PHB"],
            editions: Self.editions,
            progress: manager.subprogress(assigningCount: 1),
        )
        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) returns the file of each source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["MM", "XMM"],
            configuration: Bestiary.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].creatures.contains { $0.name == "Goblin" && $0.source == "MM" })
        #expect(containers[1].creatures.contains { $0.name == "Goblin Warrior" && $0.source == "XMM" })
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) gives content the edition of its source`(
    ) async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        // The goblin of the Monster Manual (2014) has been reprinted, so only its source could make it modern.
        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["MM"],
            configuration: Bestiary.emptyConfiguration(editions: ["MM": .modern]),
            progress: progress(),
        )
        let goblin = try #require(containers.first?.creatures.first { $0.name == "Goblin" })
        #expect(goblin.edition == .modern)
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) leaves out a source that has no file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["XMM", "XPHB"],
            configuration: Bestiary.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 1)
        #expect(containers[0].creatures.contains { $0.name == "Goblin Warrior" })
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) returns the files of every collection`(
    ) async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folderURL) }
        try ImporterTests.writeData(to: folderURL)
        let loader = ContentLoader(origin: .folder(folderURL), cache: cache)

        // The lore about creatures is in a file of its own for each source, found by an index of its own.
        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["XMM"],
            configuration: Bestiary.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].creatures.contains { $0.name == "Goblin Warrior" })
        #expect(containers[1].fluff.map(\.name) == ["Goblin Warrior"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) takes parents from another file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["$MP", "MM"],
            configuration: configuration(loader: loader),
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].creatures.map(\.name) == ["Marty"])
        #expect(containers[1].creatures.contains { $0.name == "Mage" })
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) takes parents from the configuration`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        var configuration = try await configuration(loader: loader)
        try #require(Bestiary.previews["MM"]).addParents(to: &configuration)

        let containers = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["$MP"],
            configuration: configuration,
            progress: progress(),
        )
        try #require(containers.count == 1)
        #expect(containers[0].creatures.map(\.name) == ["Marty"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) resolves every kind in a file`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let json = """
        {
            "item": [
                { "name": "Crystal", "source": "PHB" }
            ],
            "itemGroup": [
                { "name": "Arcane Focus", "source": "PHB" },
                { "name": "Fancy Focus", "source": "DMG", "_copy": { "name": "Arcane Focus", "source": "PHB" } }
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
            sources: ["DMG"],
            configuration: Items.emptyConfiguration(editions: Self.editions),
            progress: progress(),
        )
        try #require(containers.count == 2)
        #expect(containers[0].items.map(\.name) == ["Crystal"])
        #expect(containers[0].groups.map(\.name) == ["Arcane Focus", "Fancy Focus"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) throws for a parent it isn't given`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.loadResolvingCopies(
                Bestiary.self,
                sources: ["$MP"],
                configuration: configuration(loader: loader),
                progress: progress(),
            )
        }
        #expect(error.path == "data/bestiary/bestiary-$mp.json")
        #expect((error.underlyingError as? UnresolvedCopiesError)?.sources[.creature] == ["MM"])
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) throws for a template it isn't given`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.loadResolvingCopies(
                Bestiary.self,
                sources: ["$MP", "MM"],
                configuration: Bestiary.emptyConfiguration(editions: Self.editions),
                progress: progress(),
            )
        }
        #expect(error.path == "data/bestiary/bestiary-$mp.json")
        #expect(error.underlyingError is UnresolvedCopiesError)
    }

    @Test
    func `loadResolvingCopies(_:sources:configuration:progress:) completes its progress`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manager = ProgressManager(totalCount: 1)
        _ = try await loader.loadResolvingCopies(
            Bestiary.self,
            sources: ["$MP", "MM"],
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
            sources: ["MM", "$MP"],
            progress: progress(),
        )
        #expect(metadata.keys.sorted() == ["$MP"])
        #expect(metadata["$MP"]?.dependencies == [.creature: ["MM"]])
    }

    @Test
    func `metadata(at:sources:progress:) leaves out a source that has no file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let metadata = try await loader.metadata(at: Bestiary.location, sources: ["PHB"], progress: progress())
        #expect(metadata.isEmpty)
    }

    @Test
    func `metadata(at:sources:progress:) returns nothing for one file of every source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let metadata = try await loader.metadata(
            at: CreatureTemplates.location,
            sources: ["PHB"],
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
            sources: ["MM", "$MP"],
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
