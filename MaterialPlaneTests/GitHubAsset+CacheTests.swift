//
//  GitHubAsset+CacheTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct GitHubAssetCacheTests {
    @Test
    func `cache URL`() async throws {
        let release = try #require(await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
            .first)
        #expect(release.assets[0].cacheURL == URL.cachesDirectory.appending(
            path: release.assets[0].name,
            directoryHint: .notDirectory,
        ))
    }
}
