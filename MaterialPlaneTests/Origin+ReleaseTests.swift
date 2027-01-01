//
//  Origin+ReleaseTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct OriginReleaseTests {
    static let images = GitHubRepository(owner: "5etools-mirror-3", name: "5etools-img")
    static let repository = GitHubRepository(owner: "5etools-mirror-3", name: "5etools-src")

    @Test
    func `init(repository:images:releases:imageReleases:) is at the latest release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
        let imageReleases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-img", extension: "json"))

        let origin = Origin(
            repository: Self.repository,
            images: Self.images,
            releases: releases,
            imageReleases: imageReleases,
        )
        #expect(origin == .repository(Self.repository, images: Self.images, tag: "v1"))
    }

    @Test
    func `init(repository:images:releases:imageReleases:) fails without images at the same tag`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
        let imageReleases = try await GitHubRelease.releasesFrom(url: URL.resource("releases", extension: "json"))

        let origin = Origin(
            repository: Self.repository,
            images: Self.images,
            releases: releases,
            imageReleases: imageReleases,
        )
        #expect(origin == nil)
    }

    @Test
    func `updated(urlSession:) lists the releases and is at the latest`() async throws {
        let repository = GitHubRepository(owner: UUID().uuidString, name: "5etools-src")
        let images = GitHubRepository(owner: repository.owner, name: "5etools-img")
        try StubURLProtocol.stub(
            GitHubRelease.urlFor(owner: repository.owner, name: repository.name),
            .init(body: Data(contentsOf: URL.resource("5etools-src", extension: "json"))),
        )
        try StubURLProtocol.stub(
            GitHubRelease.urlFor(owner: images.owner, name: images.name),
            .init(body: Data(contentsOf: URL.resource("5etools-img", extension: "json"))),
        )

        let origin = Origin.repository(repository, images: images, tag: "v0")
        let updated = try await origin.updated(urlSession: StubURLProtocol.urlSession())
        #expect(updated == .repository(repository, images: images, tag: "v1"))
    }

    @Test
    func `updated(urlSession:) is nil for an origin that isn't at a release`() async throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        #expect(try await Origin.site(url).updated(urlSession: StubURLProtocol.urlSession()) == nil)
    }

    @Test
    func `updated(releases:imageReleases:) is at the latest release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
        let imageReleases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-img", extension: "json"))

        let origin = Origin.repository(Self.repository, images: Self.images, tag: "v0")
        let updated = origin.updated(releases: releases, imageReleases: imageReleases)
        #expect(updated == .repository(Self.repository, images: Self.images, tag: "v1"))
    }

    @Test
    func `updated(releases:imageReleases:) is nil when already at the latest release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
        let imageReleases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-img", extension: "json"))

        let origin = Origin.repository(Self.repository, images: Self.images, tag: "v1")
        #expect(origin.updated(releases: releases, imageReleases: imageReleases) == nil)

        // The version that the release holds isn't part of which release it is.
        let readOrigin = origin.with(version: "2.43.0")
        #expect(readOrigin.updated(releases: releases, imageReleases: imageReleases) == nil)
    }

    @Test
    func `updated(releases:imageReleases:) is nil for an origin that isn't at a release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
        let imageReleases = try await GitHubRelease.releasesFrom(url: URL.resource("5etools-img", extension: "json"))

        let origin = Origin.homebrewRepository(Self.repository, branch: "master")
        #expect(origin.updated(releases: releases, imageReleases: imageReleases) == nil)
    }
}
