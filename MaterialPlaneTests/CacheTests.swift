//
//  CacheTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CacheTests {
    /// Contents of the file that tests fetch.
    static let contents = Data(#"{"item":[]}"#.utf8)

    /// Cache of its own for each test, so that tests don't share fetched files.
    private let cache: Cache

    /// Directory of the cache, which a second cache can share to stand for a later run of the app.
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)

    /// Create the cache in its directory.
    init() {
        cache = Cache(directory: directory, urlSession: StubURLProtocol.urlSession())
    }

    /// Returns progress for a fetch whose progress isn't being tested.
    /// - Returns: Progress of a manager that nothing watches.
    private func progress() -> Subprogress {
        ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
    }

    @Test
    func `file(for:isImmutable:progress:) fetches the contents of the URL`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        #expect(try Data(contentsOf: fileURL) == Self.contents)
        #expect(fileURL.lastPathComponent == "items.json")
        #expect(fileURL.isDescendant(of: directory))
    }

    @Test
    func `file(for:isImmutable:progress:) fetches a URL once however often it is asked for`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        let secondFileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        #expect(secondFileURL == fileURL)
        #expect(StubURLProtocol.requests(for: url).count == 1)
    }

    @Test
    func `file(for:isImmutable:progress:) shares a fetch between callers asking at the same time`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        async let fileURL = cache.file(for: url, isImmutable: false, progress: progress())
        async let secondFileURL = cache.file(for: url, isImmutable: false, progress: progress())
        let fileURLs = try await [fileURL, secondFileURL]
        #expect(fileURLs[0] == fileURLs[1])
        #expect(StubURLProtocol.requests(for: url).count == 1)
    }

    @Test
    func `file(for:isImmutable:progress:) keeps files with the same name apart`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        let otherURL = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))
        StubURLProtocol.stub(otherURL, .init(body: Data("{}".utf8)))

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        let otherFileURL = try await cache.file(for: otherURL, isImmutable: false, progress: progress())
        #expect(try Data(contentsOf: fileURL) == Self.contents)
        #expect(try Data(contentsOf: otherFileURL) == Data("{}".utf8))
    }

    @Test
    func `file(for:isImmutable:progress:) throws the status when the server refuses`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(statusCode: 403))

        await #expect(throws: Cache.FetchError.unexpectedStatus(403)) {
            _ = try await cache.file(for: url, isImmutable: false, progress: progress())
        }
    }

    @Test
    func `file(for:isImmutable:progress:) fetches again after a failure`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(statusCode: 404), .init(body: Self.contents))

        await #expect(throws: Cache.FetchError.unexpectedStatus(404)) {
            _ = try await cache.file(for: url, isImmutable: false, progress: progress())
        }

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        #expect(try Data(contentsOf: fileURL) == Self.contents)
        #expect(StubURLProtocol.requests(for: url).count == 2)
    }

    @Test
    func `file(for:isImmutable:progress:) reports the bytes fetched`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let manager = ProgressManager(totalCount: 1)
        _ = try await cache.file(for: url, isImmutable: false, progress: manager.subprogress(assigningCount: 1))
        #expect(manager.fractionCompleted == 1)
        #expect(manager.summary(of: \.totalByteCount) == UInt64(Self.contents.count))
        #expect(manager.summary(of: \.completedByteCount) == UInt64(Self.contents.count))
    }

    @Test
    func `file(for:isImmutable:progress:) completes the progress of a URL already fetched`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        _ = try await cache.file(for: url, isImmutable: false, progress: progress())

        let manager = ProgressManager(totalCount: 1)
        _ = try await cache.file(for: url, isImmutable: false, progress: manager.subprogress(assigningCount: 1))
        #expect(manager.fractionCompleted == 1)
    }

    @Test
    func `file(for:isImmutable:progress:) asks whether a file from an earlier run has changed`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(
            url,
            .init(
                headers: ["ETag": #""33a64df5""#, "Last-Modified": "Sat, 05 Dec 2026 10:00:00 GMT"],
                body: Self.contents,
            ),
            .init(statusCode: 304),
        )

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())

        let laterCache = Cache(directory: directory, urlSession: StubURLProtocol.urlSession())
        let manager = ProgressManager(totalCount: 1)
        let laterFileURL = try await laterCache.file(
            for: url,
            isImmutable: false,
            progress: manager.subprogress(assigningCount: 1),
        )
        #expect(laterFileURL == fileURL)
        #expect(try Data(contentsOf: laterFileURL) == Self.contents)
        #expect(manager.fractionCompleted == 1)

        let requests = StubURLProtocol.requests(for: url)
        try #require(requests.count == 2)
        #expect(requests[0].value(forHTTPHeaderField: "If-None-Match") == nil)
        #expect(requests[1].value(forHTTPHeaderField: "If-None-Match") == #""33a64df5""#)
        #expect(requests[1].value(forHTTPHeaderField: "If-Modified-Since") == "Sat, 05 Dec 2026 10:00:00 GMT")
    }

    @Test
    func `file(for:isImmutable:progress:) fetches a file that has changed since an earlier run`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(
            url,
            .init(headers: ["ETag": #""33a64df5""#], body: Self.contents),
            .init(headers: ["ETag": #""7d1ab2c4""#], body: Data("{}".utf8)),
        )

        _ = try await cache.file(for: url, isImmutable: false, progress: progress())

        let laterCache = Cache(directory: directory, urlSession: StubURLProtocol.urlSession())
        let laterFileURL = try await laterCache.file(for: url, isImmutable: false, progress: progress())
        #expect(try Data(contentsOf: laterFileURL) == Data("{}".utf8))
    }

    @Test
    func `file(for:isImmutable:progress:) fetches again when the file from an earlier run is missing`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(headers: ["ETag": #""33a64df5""#], body: Self.contents))

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        try FileManager.default.removeItem(at: fileURL)

        let laterCache = Cache(directory: directory, urlSession: StubURLProtocol.urlSession())
        let laterFileURL = try await laterCache.file(for: url, isImmutable: false, progress: progress())
        #expect(try Data(contentsOf: laterFileURL) == Self.contents)

        let requests = StubURLProtocol.requests(for: url)
        try #require(requests.count == 2)
        #expect(requests[1].value(forHTTPHeaderField: "If-None-Match") == nil)
    }

    @Test
    func `file(for:isImmutable:progress:) doesn't ask about an immutable file from an earlier run`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let fileURL = try await cache.file(for: url, isImmutable: true, progress: progress())

        let laterCache = Cache(directory: directory, urlSession: StubURLProtocol.urlSession())
        let laterFileURL = try await laterCache.file(for: url, isImmutable: true, progress: progress())
        #expect(laterFileURL == fileURL)
        #expect(StubURLProtocol.requests(for: url).count == 1)
    }

    @Test
    func `removeFiles(unusedSince:) removes files last asked for before the date`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        await cache.removeFiles(unusedSince: Date.now + 60)
        #expect(!FileManager.default.fileExists(atPath: fileURL.filePath))
    }

    @Test
    func `removeFiles(unusedSince:) keeps files asked for since the date`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let fileURL = try await cache.file(for: url, isImmutable: false, progress: progress())
        await cache.removeFiles(unusedSince: Date.now - 60)
        #expect(FileManager.default.fileExists(atPath: fileURL.filePath))
    }

    @Test
    func `errorDescription of an unexpected status gives the status`() throws {
        let error = Cache.FetchError.unexpectedStatus(403)
        let errorDescription = try #require(error.errorDescription)
        #expect(errorDescription.contains("403"))
        #expect(error.localizedDescription == errorDescription)
    }
}
