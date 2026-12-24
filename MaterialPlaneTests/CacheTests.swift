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

    /// Directory of the cache.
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
    func `file(for:progress:) fetches the contents of the URL`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let fileURL = try await cache.file(for: url, progress: progress())
        #expect(try Data(contentsOf: fileURL) == Self.contents)
        #expect(fileURL.lastPathComponent == "items.json")
        #expect(fileURL.isDescendant(of: directory))
    }

    @Test
    func `file(for:progress:) fetches a URL once however often it is asked for`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let fileURL = try await cache.file(for: url, progress: progress())
        let secondFileURL = try await cache.file(for: url, progress: progress())
        #expect(secondFileURL == fileURL)
        #expect(StubURLProtocol.requests(for: url).count == 1)
    }

    @Test
    func `file(for:progress:) shares a fetch between callers asking at the same time`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        async let fileURL = cache.file(for: url, progress: progress())
        async let secondFileURL = cache.file(for: url, progress: progress())
        let fileURLs = try await [fileURL, secondFileURL]
        #expect(fileURLs[0] == fileURLs[1])
        #expect(StubURLProtocol.requests(for: url).count == 1)
    }

    @Test
    func `file(for:progress:) keeps files with the same name apart`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        let otherURL = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))
        StubURLProtocol.stub(otherURL, .init(body: Data("{}".utf8)))

        let fileURL = try await cache.file(for: url, progress: progress())
        let otherFileURL = try await cache.file(for: otherURL, progress: progress())
        #expect(try Data(contentsOf: fileURL) == Self.contents)
        #expect(try Data(contentsOf: otherFileURL) == Data("{}".utf8))
    }

    @Test
    func `file(for:progress:) throws the status when the server refuses`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(statusCode: 403))

        await #expect(throws: Cache.FetchError.unexpectedStatus(403)) {
            _ = try await cache.file(for: url, progress: progress())
        }
    }

    @Test
    func `file(for:progress:) fetches again after a failure`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(statusCode: 404), .init(body: Self.contents))

        await #expect(throws: Cache.FetchError.unexpectedStatus(404)) {
            _ = try await cache.file(for: url, progress: progress())
        }

        let fileURL = try await cache.file(for: url, progress: progress())
        #expect(try Data(contentsOf: fileURL) == Self.contents)
        #expect(StubURLProtocol.requests(for: url).count == 2)
    }

    @Test
    func `file(for:progress:) reports the bytes fetched`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        let manager = ProgressManager(totalCount: 1)
        _ = try await cache.file(for: url, progress: manager.subprogress(assigningCount: 1))
        #expect(manager.fractionCompleted == 1)
        #expect(manager.summary(of: \.totalByteCount) == UInt64(Self.contents.count))
        #expect(manager.summary(of: \.completedByteCount) == UInt64(Self.contents.count))
    }

    @Test
    func `file(for:progress:) completes the progress of a URL already fetched`() async throws {
        let url = try #require(URL(string: "https://\(UUID().uuidString).example/data/items.json"))
        StubURLProtocol.stub(url, .init(body: Self.contents))

        _ = try await cache.file(for: url, progress: progress())

        let manager = ProgressManager(totalCount: 1)
        _ = try await cache.file(for: url, progress: manager.subprogress(assigningCount: 1))
        #expect(manager.fractionCompleted == 1)
    }
}
