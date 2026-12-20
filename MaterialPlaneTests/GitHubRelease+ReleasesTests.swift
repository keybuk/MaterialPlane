//
//  GitHubRelease+ReleasesTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct GitHubReleasesTests {
    @Test
    func `urlFor(owner:name:)`() throws {
        let url = GitHubRelease.urlFor(owner: "octocat", name: "Hello-World")
        #expect(try url == #require(URL(string: "https://api.github.com/repos/octocat/Hello-World/releases")))
    }

    @Test
    func `releasesFrom(url:) returns releases`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("releases", extension: "json"))
        let release = try #require(releases.first, "Missing release")
        #expect(release.name == "v1.0.0")

        let asset = try #require(release.assets.first, "Missing asset")
        #expect(asset.name == "example.zip")
    }

    @Test
    func `latest returns latest release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("releases", extension: "json"))
        let release = try #require(releases.latest)
        #expect(release.name == "v1.0.0")
    }

    @Test
    func `[name:] returns release from collection`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: URL.resource("releases", extension: "json"))
        let release = try #require(releases[name: "v1.0.0"])
        #expect(release.name == "v1.0.0")

        #expect(releases[name: "v2.0.0"] == nil)
    }
}
