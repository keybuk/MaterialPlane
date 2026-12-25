//
//  ManifestTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct ManifestTests {
    /// Where the bestiary of each source is found.
    static let bestiaries = ContentFileLocation.indexed(
        indexPath: Bestiary.jsonIndexPath,
        basePath: Bestiary.jsonBasePath,
    )

    /// Cache of its own for each test, so that tests don't share fetched files.
    private let cache = Cache(
        directory: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory),
        urlSession: StubURLProtocol.urlSession(),
    )

    @Test
    func `allSources follows requirements all the way down`() {
        var manifest = Manifest(sources: ["A"])
        manifest.requirements = ["A": ["B"], "B": ["C"], "D": ["E"]]

        #expect(manifest.allSources == ["A", "B", "C"])
    }

    @Test
    func `allSources ends when sources require each other`() {
        var manifest = Manifest(sources: ["A"])
        manifest.requirements = ["A": ["B"], "B": ["A"]]

        #expect(manifest.allSources == ["A", "B"])
    }

    @Test
    func `requiredSources leaves out the sources that were chosen`() {
        var manifest = Manifest(sources: ["A", "B"])
        manifest.requirements = ["A": ["B", "C"]]

        #expect(manifest.requiredSources == ["C"])
    }

    @Test
    func `require(_:for:) adds the dependencies of every kind`() {
        var manifest = Manifest(sources: ["A"])
        manifest.require(Meta(dependencies: [.monster: ["B"], .spell: ["C"]]), for: "A")

        #expect(manifest.requirements == ["A": ["B", "C"]])
    }

    @Test
    func `require(_:for:) adds the sources that hold content of the source`() {
        var manifest = Manifest(sources: ["A"])
        manifest.require(Meta(otherSources: [.monster: ["B": "A"]]), for: "A")

        #expect(manifest.requirements == ["A": ["B"]])
    }

    @Test
    func `require(_:for:) leaves out the source itself`() {
        var manifest = Manifest(sources: ["A"])
        manifest.require(Meta(dependencies: [.monster: ["A", "B"]]), for: "A")

        #expect(manifest.requirements == ["A": ["B"]])
    }

    @Test
    func `init(sources:locations:loader:progress:) reads the requirements of each source`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manifest = try await Manifest(
            sources: ["TftYP"],
            locations: [Self.bestiaries],
            loader: loader,
            progress: ProgressManager(totalCount: 1).subprogress(assigningCount: 1),
        )
        #expect(manifest.sources == ["TftYP"])
        #expect(manifest.requirements == ["TftYP": ["MM", "MTF", "VGM"], "MM": [], "MTF": [], "VGM": []])
        #expect(manifest.requiredSources == ["MM", "MTF", "VGM"])
    }

    @Test
    func `init(sources:locations:loader:progress:) requires nothing of a source that has no file`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manifest = try await Manifest(
            sources: ["PHB"],
            locations: [Self.bestiaries],
            loader: loader,
            progress: ProgressManager(totalCount: 1).subprogress(assigningCount: 1),
        )
        #expect(manifest.requirements == ["PHB": []])
        #expect(manifest.requiredSources.isEmpty)
    }

    @Test
    func `init(sources:locations:loader:progress:) completes its progress`() async throws {
        let loader = ContentLoader(origin: .folder(URL.previewContent), cache: cache)

        let manager = ProgressManager(totalCount: 1)
        _ = try await Manifest(
            sources: ["TftYP"],
            locations: [Self.bestiaries],
            loader: loader,
            progress: manager.subprogress(assigningCount: 1),
        )
        #expect(manager.fractionCompleted == 1)
    }
}
