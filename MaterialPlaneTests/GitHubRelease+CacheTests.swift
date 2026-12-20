//
//  GitHubRelease+CacheTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct GitHubReleaseCacheTests {
    private func releaseFor(_ name: String) async throws -> GitHubRelease {
        var release = try #require(await GitHubRelease.releasesFrom(url: URL.resource(name, extension: "json")).first)
        let uniqueName = UUID().uuidString
        for idx in release.assets.indices {
            let pathExtension = release.assets[idx].browserDownloadURL.pathExtension
            release.assets[idx].name = "\(uniqueName)-\(name).\(pathExtension)"
            release.assets[idx].browserDownloadURL = try URL.resource(name, extension: pathExtension)
        }
        return release
    }

    private func cleanup(release: GitHubRelease) {
        for asset in release.assets {
            try? FileManager.default.removeItem(at: asset.cacheURL)
        }
        try? FileManager.default.removeItem(at: release.recombinedURL)
    }

    @Test
    func `recombined URL`() async throws {
        let release = try #require(await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
            .first)
        let baseName = release.zipAssets[0].cacheURL
            .deletingPathExtension()
            .lastPathComponent
        #expect(release.recombinedURL == URL.cachesDirectory.appending(
            path: "\(baseName)-fixed.zip",
            directoryHint: .notDirectory,
        ))
    }

    @Test
    func `zipAssets returns ZIP assets from release`() async throws {
        let release = try #require(await GitHubRelease.releasesFrom(url: URL.resource("5etools-src", extension: "json"))
            .first)

        let assets = release.zipAssets
        #expect(assets.count == 1)

        #expect(assets[0].name == "5etools-src.zip")
        #expect(assets[0].contentType == "application/zip")
    }

    @Test
    func `zipPartAssets returns ZIP part assets from release`() async throws {
        let release = try #require(await GitHubRelease.releasesFrom(url: URL.resource("5etools-img", extension: "json"))
            .first)

        let assets = release.zipPartAssets
        #expect(assets.count == 3)

        #expect(assets[0].name == "5etools-img.z01")
        #expect(assets[0].contentType == "application/octet-stream")

        #expect(assets[1].name == "5etools-img.z02")
        #expect(assets[1].contentType == "application/octet-stream")

        #expect(assets[2].name == "5etools-img.zip")
        #expect(assets[2].contentType == "application/zip")
    }

    @Test
    func `downloadIntoCache(activities:) with single zip asset`() async throws {
        let activities = await Activities()
        let release = try await releaseFor("5etools-src")
        defer { cleanup(release: release) }

        let url = try await release.downloadIntoCache(activities: activities)

        #expect(url != nil)
        #expect(url?.isFileURL == true)
        #expect(url?.lastPathComponent == release.assets[0].name)
        #expect(url?.isDescendant(of: URL.cachesDirectory) == true)

        try #require(url?.checkResourceIsReachable() == true)
    }

    @Test
    func `downloadIntoCache(activities:) with multipart zip asset`() async throws {
        let activities = await Activities()
        let release = try await releaseFor("5etools-img")
        defer { cleanup(release: release) }

        let url = try await release.downloadIntoCache(activities: activities)

        // URL returned should be the ZIP file part.
        #expect(url != nil)
        #expect(url?.isFileURL == true)
        #expect(url?.lastPathComponent == release.zipAssets[0].name)
        #expect(url?.isDescendant(of: URL.cachesDirectory) == true)

        // Make sure all the parts are downloaded.
        for asset in release.assets {
            try #require(asset.cacheURL.checkResourceIsReachable() == true)
        }
    }

    @Test
    func `downloadIntoCache(activities:) throws error if downloading failed`() async throws {
        let activities = await Activities()
        var release = try await releaseFor("5etools-src")
        release.assets[0].browserDownloadURL = try URL.resource("5etools-src", extension: "zip")
            .deletingLastPathComponent()
            .appending(path: "5etools-src.xyz", directoryHint: .notDirectory)
        defer { cleanup(release: release) }

        let error = await #expect(throws: URLError.self) {
            try await release.downloadIntoCache(activities: activities)
        }
        #expect(error?.code == .fileDoesNotExist)
    }

    @Test
    func `downloadIntoCache(activities:) throws error if digest did not match`() async throws {
        let activities = await Activities()
        var release = try await releaseFor("5etools-src")
        release.assets[0].browserDownloadURL = try URL.resource("5etools-img", extension: "zip")
        defer { cleanup(release: release) }

        await #expect(throws: URLSession.DownloadError.digestMismatch) {
            try await release.downloadIntoCache(activities: activities)
        }
    }

    @Test
    func `recombineArchive(_:activities:)`() async throws {
        let activities = await Activities()
        let release = try await releaseFor("5etools-img")
        defer { cleanup(release: release) }

        // Copy ZIP assets over to the cache directory.
        for asset in release.assets {
            try FileManager.default.copyItem(at: asset.browserDownloadURL,
                                             to: asset.cacheURL)
        }

        let url = try await release.recombineArchive(release.zipAssets[0].cacheURL, activities: activities)

        #expect(url.isFileURL == true)
        #expect(url.lastPathComponent == release.recombinedURL.lastPathComponent)
        #expect(url.isDescendant(of: URL.cachesDirectory) == true)
    }

    @Test
    func `recombineArchive(_:activities:) throws error on failure`() async throws {
        let activities = await Activities()
        let release = try await releaseFor("5etools-img")
        defer { cleanup(release: release) }

        let error = await #expect(throws: CocoaError.self) {
            try await release.recombineArchive(release.zipAssets[0].cacheURL, activities: activities)
        }
        #expect(error?.code == .fileWriteUnknown)
    }

    @Test
    func `removeFromCache()`() async throws {
        let release = try await releaseFor("5etools-img")
        defer { cleanup(release: release) }

        // Copy ZIP assets over to the cache directory.
        for asset in release.assets {
            try FileManager.default.copyItem(at: asset.browserDownloadURL,
                                             to: asset.cacheURL)
        }

        // Create a recombined ZIP.
        try FileManager.default.copyItem(at: URL.resource("5etools-src", extension: "zip"),
                                         to: release.recombinedURL)

        release.removeFromCache()

        // Make sure all the files are gone.
        for asset in release.assets {
            #expect(throws: NSError.self) {
                try asset.cacheURL.checkResourceIsReachable()
            }
        }

        #expect(throws: NSError.self) {
            try release.recombinedURL.checkResourceIsReachable()
        }
    }
}
