//
//  Origin+CheckTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/31/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct OriginCheckTests {
    /// Cache of its own for each test, so that tests don't share fetched files.
    private let cache = Cache(
        directory: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory),
        urlSession: StubURLProtocol.urlSession(),
    )

    /// Returns a changelog whose latest release is of a version.
    /// - Parameter version: Version of the release.
    /// - Returns: Changelog as JSON.
    private func changelog(version: String) -> Data {
        Data(#"[{"ver": "\#(version)", "date": "2026-12-05", "txt": "- Added content"}]"#.utf8)
    }

    /// Answer the requests for the releases of a repository with those of a resource.
    /// - Parameters:
    ///   - repository: Repository whose releases are asked for.
    ///   - resource: Name of the resource holding the releases.
    /// - Throws: An error if the resource can't be read.
    private func stub(_ repository: GitHubRepository, resource: String) throws {
        try StubURLProtocol.stub(
            GitHubRelease.urlFor(owner: repository.owner, name: repository.name),
            .init(body: Data(contentsOf: URL.resource(resource, extension: "json"))),
        )
    }

    @Test
    func `check(cache:urlSession:) gives a folder at the version it holds`() async throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let fileURL = folderURL.appending(path: Changelog.jsonPath, directoryHint: .notDirectory)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        defer { try? FileManager.default.removeItem(at: folderURL) }
        try changelog(version: "2.42.0").write(to: fileURL)

        let check = try await Origin.folder(folderURL).check(cache: cache, urlSession: StubURLProtocol.urlSession())
        let origin = try #require(check)
        #expect(origin == .folder(folderURL, version: "2.42.0"))

        // Checked again, the folder is at the version it was found at.
        #expect(try await origin.check(cache: cache, urlSession: StubURLProtocol.urlSession()) == nil)

        // A folder changes where it is, so a later check reads it again.
        try changelog(version: "2.43.0").write(to: fileURL)
        let laterCheck = try await origin.check(cache: cache, urlSession: StubURLProtocol.urlSession())
        #expect(laterCheck == .folder(folderURL, version: "2.43.0"))
    }

    @Test
    func `check(cache:urlSession:) gives the later release of a repository, with its version`() async throws {
        let repository = GitHubRepository(owner: UUID().uuidString, name: "5etools-src")
        let images = GitHubRepository(owner: repository.owner, name: "5etools-img")
        try stub(repository, resource: "5etools-src")
        try stub(images, resource: "5etools-img")
        StubURLProtocol.stub(
            repository.rawURL(reference: "v1", path: Changelog.jsonPath),
            .init(body: changelog(version: "2.43.0")),
        )

        let origin = Origin.repository(repository, images: images, tag: "v0", version: "2.42.0")
        let check = try await origin.check(cache: cache, urlSession: StubURLProtocol.urlSession())
        #expect(check == .repository(repository, images: images, tag: "v1", version: "2.43.0"))
    }

    @Test
    func `check(cache:urlSession:) is nil for a repository at its latest release`() async throws {
        let repository = GitHubRepository(owner: UUID().uuidString, name: "5etools-src")
        let images = GitHubRepository(owner: repository.owner, name: "5etools-img")
        try stub(repository, resource: "5etools-src")
        try stub(images, resource: "5etools-img")
        StubURLProtocol.stub(
            repository.rawURL(reference: "v1", path: Changelog.jsonPath),
            .init(body: changelog(version: "2.43.0")),
        )

        // A repository that hasn't been read is given the version that its release holds.
        let origin = Origin.repository(repository, images: images, tag: "v1")
        let check = try await origin.check(cache: cache, urlSession: StubURLProtocol.urlSession())
        let readOrigin = try #require(check)
        #expect(readOrigin == .repository(repository, images: images, tag: "v1", version: "2.43.0"))

        #expect(try await readOrigin.check(cache: cache, urlSession: StubURLProtocol.urlSession()) == nil)
    }

    @Test
    func `check(cache:urlSession:) is nil for Homebrew`() async throws {
        let repository = GitHubRepository(owner: UUID().uuidString, name: "homebrew")
        let origin = Origin.homebrewRepository(repository, branch: "master")
        #expect(try await origin.check(cache: cache, urlSession: StubURLProtocol.urlSession()) == nil)

        let fileURL = try #require(URL(string: "https://\(UUID().uuidString).example/Creatures.json"))
        let file = Origin.homebrewFile(fileURL)
        #expect(try await file.check(cache: cache, urlSession: StubURLProtocol.urlSession()) == nil)
    }

    @Test
    func `check(cache:urlSession:) throws for an origin that can't be read`() async throws {
        let siteURL = try #require(URL(string: "https://\(UUID().uuidString).example"))
        StubURLProtocol.stub(
            siteURL.appending(path: Changelog.jsonPath, directoryHint: .notDirectory),
            .init(statusCode: 404),
        )

        await #expect(throws: ContentLoaderError.self) {
            _ = try await Origin.site(siteURL).check(cache: cache, urlSession: StubURLProtocol.urlSession())
        }
    }
}
