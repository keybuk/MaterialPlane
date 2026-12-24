//
//  Cache.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import AsyncAlgorithms
import CryptoKit
import Foundation

/// Files fetched from the web, kept on disk so that each is only fetched once.
///
/// However many callers ask for a URL during a run of the app, and however many of them ask at the same time, one
/// request is made for it, and everyone gets the same file. Callers read the file from disk, so the cache never holds
/// the contents of a file in memory.
actor Cache {
    /// Cache shared by the whole app.
    static let shared = Cache(directory: URL.cachesDirectory.appending(path: "Content", directoryHint: .isDirectory))

    /// Directory that fetched files are kept in.
    let directory: URL

    /// Fetches made during this run of the app, whether finished or not, by the URL fetched.
    private var fetches: [URL: Task<URL, any Error>] = [:]

    /// Session that requests are made with.
    private let urlSession: URLSession

    /// Create a cache.
    /// - Parameters:
    ///   - directory: Directory that fetched files are kept in, which is created when the first file is fetched.
    ///   - urlSession: Session that requests are made with.
    init(directory: URL, urlSession: URLSession = .shared) {
        self.directory = directory
        self.urlSession = urlSession
    }

    /// Download a URL into its file.
    /// - Parameters:
    ///   - url: URL to fetch.
    ///   - manager: Manager to report the progress of the fetch to, which has a total of one until the number of
    ///     bytes is known.
    /// - Returns: URL of the file on disk.
    /// - Throws: ``FetchError`` if the server doesn't answer with the file, or an error if the request or writing
    ///   the file fails.
    private func download(_ url: URL, manager: ProgressManager) async throws -> URL {
        let fileURL = fileURL(for: url)

        // The file is the cache, so the session isn't to keep a second copy of everything.
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (bytes, response) = try await urlSession.bytes(for: request)
        if let response = response as? HTTPURLResponse, response.statusCode != 200 {
            throw FetchError.unexpectedStatus(response.statusCode)
        }

        try await write(bytes, expectedLength: response.expectedContentLength, to: fileURL, manager: manager)

        return fileURL
    }

    /// Returns a file holding the contents of a URL, fetching it if this is the first time it has been asked for.
    /// - Parameters:
    ///   - url: URL to fetch.
    ///   - progress: Progress of the fetch. When another caller started it, this is complete once that fetch is.
    /// - Returns: URL of the file on disk.
    /// - Throws: ``FetchError`` if the server doesn't answer with the file, or an error if the request or writing
    ///   the file fails. A URL that failed is fetched again the next time it is asked for.
    func file(for url: URL, progress: consuming Subprogress) async throws -> URL {
        if let fetch = fetches[url] {
            return try await fetch.value
        }

        // Start reporting here, since a task can't take over the progress this function was given.
        let manager = progress.start(totalCount: 1)
        let fetch = Task {
            do {
                return try await download(url, manager: manager)
            } catch {
                fetches[url] = nil
                throw error
            }
        }
        fetches[url] = fetch

        return try await fetch.value
    }

    /// Returns the URL of the file that the contents of a URL are kept in.
    /// - Parameter url: URL that is fetched.
    /// - Returns: URL of the file, which has the name of the file fetched and a directory of its own.
    ///
    /// The directory is named for a digest of the URL, so that the same URL always has the same file, and files with
    /// the same name from different places keep their names without replacing each other.
    private func fileURL(for url: URL) -> URL {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        let directoryName = digest.map { byte in String(format: "%02x", byte) }.joined()

        return directory
            .appending(path: directoryName, directoryHint: .isDirectory)
            .appending(path: url.lastPathComponent, directoryHint: .notDirectory)
    }

    /// Number of bytes written to a file at a time, and so how often progress is reported.
    private static let chunkLength = 64 * 1024

    /// Write the bytes of a response to a file.
    /// - Parameters:
    ///   - bytes: Bytes of the response.
    ///   - expectedLength: Number of bytes the response said to expect, or negative when it didn't say.
    ///   - fileURL: URL of the file to write, which is replaced if it exists.
    ///   - manager: Manager to report the bytes written to.
    /// - Throws: An error if the response fails part way, or the file can't be written.
    private func write(
        _ bytes: URLSession.AsyncBytes,
        expectedLength: Int64,
        to fileURL: URL,
        manager: ProgressManager,
    ) async throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        // Write beside the file, so that a fetch that fails part way never leaves part of a file to be given out.
        let partialURL = fileURL.appendingPathExtension("partial")
        guard fileManager.createFile(atPath: partialURL.filePath, contents: nil) else {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: partialURL.filePath])
        }
        defer { try? fileManager.removeItem(at: partialURL) }

        // Count in bytes from here on, with no total when the response didn't say how many to expect.
        manager.setCounts { _, total in
            total = if expectedLength >= 0 { Int(clamping: expectedLength) } else { nil }
        }
        if expectedLength >= 0 {
            manager.totalByteCount = UInt64(clamping: expectedLength)
        }

        let handle = try FileHandle(forWritingTo: partialURL)
        var bytesWritten = 0
        for try await chunk in bytes.chunks(ofCount: Self.chunkLength) {
            try handle.write(contentsOf: chunk)

            bytesWritten += chunk.count
            manager.setCounts { completed, _ in completed = bytesWritten }
            manager.completedByteCount = UInt64(bytesWritten)
        }
        try handle.close()

        // The response may not have said how many bytes to expect, or may have been wrong.
        manager.setCounts { completed, total in
            completed = bytesWritten
            total = bytesWritten
        }

        try? fileManager.removeItem(at: fileURL)
        try fileManager.moveItem(at: partialURL, to: fileURL)
    }
}

extension Cache {
    /// Error fetching a file.
    enum FetchError: Error, Equatable, Hashable, Sendable {
        /// The server answered with a status other than the file, such as 403 when it refuses or 404 when it has no
        /// such file.
        case unexpectedStatus(Int)
    }
}
