//
//  GitHub+ZipTests.swift
//  FifthEdition
//
//  Created by Scott James Remnant on 1/1/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct GitHubZipTests {
    @Test
    func `zipAssets returns ZIP assets from release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: Resource["releases", extension: "json"])
        let release = try #require(releases.first, "Missing release")

        let assets = release.zipAssets
        #expect(assets.count == 1)

        #expect(assets[0].name == "example.zip")
        #expect(assets[0].contentType == "application/zip")
    }

    @Test
    func `zipPartAssets returns ZIP part assets from release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: Resource["releases", extension: "json"])
        var release = try #require(releases.first, "Missing release")

        var extraAsset = try #require(release.assets.first)
        extraAsset.name = "example.z01"
        extraAsset.contentType = "application/octet-stream"
        release.assets.append(extraAsset)

        let assets = release.zipPartAssets
        #expect(assets.count == 2)

        #expect(assets[0].name == "example.zip")
        #expect(assets[0].contentType == "application/zip")

        #expect(assets[1].name == "example.z01")
        #expect(assets[1].contentType == "application/octet-stream")
    }
}
