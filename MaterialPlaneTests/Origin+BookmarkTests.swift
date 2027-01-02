//
//  Origin+BookmarkTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct OriginBookmarkTests {
    static let repository = GitHubRepository(owner: "octocat", name: "Hello-World")

    @Test
    func `localURL is the folder or file on this Mac`() throws {
        let folderURL = URL.temporaryDirectory
        let fileURL = try URL.resource("releases", extension: "json")
        #expect(Origin.folder(folderURL).localURL == folderURL)
        #expect(Origin.homebrewFile(fileURL).localURL == fileURL)
    }

    @Test
    func `localURL is nil for an origin on the web`() throws {
        let url = try #require(URL(string: "https://example.com/Tower%20of%20Arrears.json"))
        #expect(Origin.homebrewFile(url).localURL == nil)
        #expect(Origin.homebrewRepository(Self.repository, branch: "master").localURL == nil)
        #expect(Origin.repository(Self.repository, images: Self.repository, tag: "v1").localURL == nil)
        #expect(Origin.site(url).localURL == nil)
    }

    @Test
    func `accessing(isolation:_:) returns what its closure returns`() async throws {
        let fileURL = try URL.resource("releases", extension: "json")
        let origin = try Origin.homebrewFile(fileURL.securityScopedBookmark())
        let data = try await origin.accessing {
            try Data(contentsOf: fileURL)
        }
        #expect(!data.isEmpty)
    }

    @Test
    func `accessing(isolation:_:) calls its closure for an origin on the web`() async throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        let value = await Origin.site(url).accessing { 20 }
        #expect(value == 20)
    }

    @MainActor
    @Test
    func `accessing(isolation:_:) calls its closure on the actor of the caller`() async throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        var count = 0
        await Origin.site(url).accessing {
            count += 1
        }
        #expect(count == 1)
    }

    @Test
    func `bookmarkData() is nil for an origin on the web`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        #expect(try Origin.site(url).bookmarkData() == nil)
    }

    @Test
    func `bookmarked() returns a folder as its bookmark finds it`() throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let bookmarked = try Origin.folder(folderURL).bookmarked()
        let bookmarkData = try #require(bookmarked.bookmarkData)
        #expect(bookmarked.origin.localURL?.filePath == folderURL.filePath)
        #expect(try bookmarked.origin.resolving(bookmarkData: bookmarkData).origin == bookmarked.origin)
        #expect(try bookmarked.origin.bookmarked().origin == bookmarked.origin)
    }

    @Test
    func `bookmarked() returns an origin on the web as it is`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        let bookmarked = try Origin.site(url).bookmarked()
        #expect(bookmarked.origin == .site(url))
        #expect(bookmarked.bookmarkData == nil)
    }

    @Test
    func `resolving(bookmarkData:) finds a folder again`() throws {
        let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let origin = Origin.folder(folderURL, version: "2.42.0")
        let bookmarkData = try #require(try origin.bookmarkData())
        let resolved = try origin.resolving(bookmarkData: bookmarkData)
        #expect(resolved.origin.localURL?.filePath == folderURL.filePath)
        #expect(resolved.origin.version == "2.42.0")
        #expect(!resolved.isStale)
    }

    @Test
    func `resolving(bookmarkData:) finds a Homebrew file again`() throws {
        let fileURL = try URL.resource("releases", extension: "json")

        let origin = Origin.homebrewFile(fileURL)
        let bookmarkData = try #require(try origin.bookmarkData())
        let resolved = try origin.resolving(bookmarkData: bookmarkData)
        #expect(resolved.origin.localURL?.filePath == fileURL.filePath)
        #expect(!resolved.isStale)
    }

    @Test
    func `resolving(bookmarkData:) returns an origin on the web as it is`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        let resolved = try Origin.site(url).resolving(bookmarkData: Data())
        #expect(resolved.origin == .site(url))
    }
}
