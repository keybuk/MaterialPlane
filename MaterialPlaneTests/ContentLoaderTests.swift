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
    /// Creatures as they are read without resolving copies, to load from files that are found in an index.
    static let bestiaries = ContentFile<Bestiary, Creature>(contents: \.creatures)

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

    @Test
    func `load(_:sources:progress:) returns the content of a file for every source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let contents = try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        #expect(contents.keys.sorted() == ["PHB"])
        #expect(contents["PHB"]?.map(\.name) == ["Drow"])
    }

    @Test
    func `load(_:sources:progress:) leaves out the sources that weren't asked for`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let contents = try await loader.load(.creatureTemplates, sources: ["XMM"], progress: progress())
        #expect(contents.isEmpty)
    }

    @Test
    func `load(_:sources:progress:) returns the content of the file of each source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let contents = try await loader.load(Self.bestiaries, sources: ["MM", "XMM"], progress: progress())
        #expect(contents.keys.sorted() == ["MM", "XMM"])
        #expect(contents["MM"]?.contains { $0.name == "Goblin" } == true)
        #expect(contents["XMM"]?.contains { $0.name == "Goblin Warrior" } == true)
    }

    @Test
    func `load(_:sources:progress:) leaves out a source that has no file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let contents = try await loader.load(Self.bestiaries, sources: ["XMM", "XPHB"], progress: progress())
        #expect(contents.keys.sorted() == ["XMM"])
    }

    @Test
    func `load(_:sources:progress:) fetches the files of a site once`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let indexURL = try stub(Bestiary.jsonIndexPath, of: siteURL)
        let bestiaryURL = try stub("\(Bestiary.jsonBasePath)/bestiary-xmm.json", of: siteURL)
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let contents = try await loader.load(Self.bestiaries, sources: ["XMM"], progress: progress())
        let secondContents = try await loader.load(Self.bestiaries, sources: ["XMM"], progress: progress())
        #expect(contents["XMM"]?.contains { $0.name == "Goblin Warrior" } == true)
        #expect(secondContents == contents)
        #expect(StubURLProtocol.requests(for: indexURL).count == 1)
        #expect(StubURLProtocol.requests(for: bestiaryURL).count == 1)
    }

    @Test
    func `load(_:sources:progress:) throws for a file that can't be fetched`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: CreatureTemplates.jsonPath, directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(statusCode: 404))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        }
        #expect(error.path == CreatureTemplates.jsonPath)
        #expect(error.underlyingError as? Cache.FetchError == .unexpectedStatus(404))
    }

    @Test
    func `load(_:sources:progress:) throws for a file that can't be decoded`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        let url = siteURL.appending(path: CreatureTemplates.jsonPath, directoryHint: .notDirectory)
        StubURLProtocol.stub(url, .init(body: Data("[]".utf8)))
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        }
        #expect(error.path == CreatureTemplates.jsonPath)
        #expect(error.underlyingError is DecodingError)
    }

    @Test
    func `load(_:sources:progress:) throws for an origin that has no other files`() async {
        let fileURL = URL.previewContent.appending(path: CreatureTemplates.jsonPath)
        let loader = ContentLoader(origin: .homebrewFile(fileURL), cache: cache)

        await #expect(throws: ContentLoaderError.self) {
            try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        }
    }

    @Test
    func `load(_:sources:progress:) completes its progress`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manager = ProgressManager(totalCount: 1)
        _ = try await loader.load(
            Self.bestiaries,
            sources: ["MM", "XMM"],
            progress: manager.subprogress(assigningCount: 1),
        )
        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `load(_:sources:configuration:parents:progress:) returns the content of each source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let contents = try await loader.load(
            .creatures,
            sources: ["MM", "XMM"],
            parents: { _ in nil },
            progress: progress(),
        )
        #expect(contents.keys.sorted() == ["MM", "XMM"])
        #expect(contents["MM"]?.contains { $0.name == "Goblin" } == true)
        #expect(contents["XMM"]?.contains { $0.name == "Goblin Warrior" } == true)
    }

    @Test
    func `load(_:sources:configuration:parents:progress:) reads the file of a parent`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        let templates = try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        let drow = try #require(templates["PHB"]?.first)

        let contents = try await loader.load(
            .creatures,
            sources: ["$MP"],
            configuration: CopyDecodingConfiguration(templates: [drow.uid: drow]),
            parents: { _ in nil },
            progress: progress(),
        )
        #expect(contents.keys.sorted() == ["$MP", "MM"])
        #expect(contents["$MP"]?.map(\.name) == ["Marty"])
        #expect(contents["MM"]?.contains { $0.name == "Mage" } == true)
    }

    @Test
    func `load(_:sources:configuration:parents:progress:) takes parents that are already known`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        let templates = try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        let drow = try #require(templates["PHB"]?.first)
        let creatures = try #require(Bestiary.previews["MM"]?.creatures)

        let contents = try await loader.load(
            .creatures,
            sources: ["$MP"],
            configuration: CopyDecodingConfiguration(templates: [drow.uid: drow]),
            parents: { sources in
                #expect(sources == ["MM"])
                return Bestiary(creatures)
            },
            progress: progress(),
        )
        #expect(contents.keys.sorted() == ["$MP"])
        #expect(contents["$MP"]?.map(\.name) == ["Marty"])
    }

    @Test
    func `load(_:sources:configuration:parents:progress:) reads the file of an unknown parent`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        let templates = try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        let drow = try #require(templates["PHB"]?.first)

        let contents = try await loader.load(
            .creatures,
            sources: ["$MP"],
            configuration: CopyDecodingConfiguration(templates: [drow.uid: drow]),
            parents: { _ in Bestiary([]) },
            progress: progress(),
        )
        #expect(contents.keys.sorted() == ["$MP", "MM"])
    }

    @Test
    func `load(_:sources:configuration:parents:progress:) loads a kind from a container of several`() async throws {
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
            siteURL.appending(path: Items.jsonPath, directoryHint: .notDirectory),
            .init(body: Data(json.utf8)),
        )
        let loader = ContentLoader(origin: .site(siteURL), cache: cache)

        let contents = try await loader.load(.itemGroups, sources: ["DMG"], parents: { _ in nil }, progress: progress())
        #expect(contents.keys.sorted() == ["DMG"])
        #expect(contents["DMG"]?.map(\.name) == ["Fancy Focus"])
    }

    @Test
    func `load(_:sources:configuration:parents:progress:) throws for a template that can't be found`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let error = try await #require(throws: ContentLoaderError.self) {
            try await loader.load(.creatures, sources: ["$MP"], parents: { _ in nil }, progress: progress())
        }
        #expect(error.path == "\(Bestiary.jsonBasePath)/bestiary-$mp.json")
        #expect(error.underlyingError is UnresolvedCopiesError)
    }

    @Test
    func `load(_:sources:configuration:parents:progress:) completes its progress`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)
        let templates = try await loader.load(.creatureTemplates, sources: ["PHB"], progress: progress())
        let drow = try #require(templates["PHB"]?.first)

        let manager = ProgressManager(totalCount: 1)
        _ = try await loader.load(
            .creatures,
            sources: ["$MP"],
            configuration: CopyDecodingConfiguration(templates: [drow.uid: drow]),
            parents: { _ in nil },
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
}
