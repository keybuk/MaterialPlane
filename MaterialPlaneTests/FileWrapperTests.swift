//
//  FileWrapperTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/15/26.
//

import Foundation
import Testing
@testable import MaterialPlane

private class BundleLocator: NSObject {}

struct SecurityScopedFileWrapperTests {
    private var mapURL: URL {
        get throws {
            let url = try #require(
                Bundle(for: BundleLocator.self)
                    .url(forResource: "map-winter-camp-day-23x16", withExtension: "jpg"),
                "Missing test resource",
            )

            let bookmarkData = try url.bookmarkData(
                options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
            )

            var isStale = false
            return try URL(resolvingBookmarkData: bookmarkData,
                           options: .withSecurityScope,
                           bookmarkDataIsStale: &isStale)
        }
    }

    @Test
    func `init(url:) allows accessing a security scoped URL`() throws {
        let url = try mapURL
        let fileWrapper = try SecurityScopedFileWrapper(url: url)
        #expect(fileWrapper.url == url)
        try #require(try fileWrapper.url.checkResourceIsReachable())
        _ = try #require(fileWrapper.regularFileContents)
    }
}

struct TemporaryFileWrapperTests {
    @Test
    func `init(url:) makes a temporary copy of the URL`() throws {
        let url = try #require(
            Bundle(for: BundleLocator.self)
                .url(forResource: "map-winter-camp-day-23x16", withExtension: "jpg"),
            "Missing test resource",
        )

        let fileWrapper = try TemporaryFileWrapper(url: url)
        #expect(fileWrapper.url != url)
        #expect(fileWrapper.url.isFileURL)
        #expect(fileWrapper.url.standardizedFileURL.path
            .hasPrefix(URL.temporaryDirectory.standardizedFileURL.path))
        try #require(try fileWrapper.url.checkResourceIsReachable())
    }

    @Test
    func `init(regularFileWithContents:) creates a temporary file`() throws {
        let fileWrapper = try TemporaryFileWrapper(regularFileWithContents: Data())
        #expect(fileWrapper.url.isFileURL)
        #expect(fileWrapper.url.standardizedFileURL.path
            .hasPrefix(URL.temporaryDirectory.standardizedFileURL.path))
        try #require(try fileWrapper.url.checkResourceIsReachable())
    }

    @Test
    func `deinit() removes temporary file`() throws {
        let url = try #require(
            Bundle(for: BundleLocator.self)
                .url(forResource: "map-winter-camp-day-23x16", withExtension: "jpg"),
            "Missing test resource",
        )

        let temporaryURL = try TemporaryFileWrapper(url: url).url
        #expect(throws: NSError.self) {
            try temporaryURL.checkResourceIsReachable()
        }
    }
}
