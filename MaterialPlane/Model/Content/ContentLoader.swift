//
//  ContentLoader.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

/// Loads the content of an origin, one kind at a time.
///
/// A loader is made for one batch of work and then dropped. While it lasts, each file is decoded once however many
/// kinds of content are loaded from it, so the three kinds in the file of conditions and diseases cost one decode
/// between them. Files on the web are fetched through a ``Cache``, and files on this Mac are read where they are.
///
/// The loader doesn't ask for access to the folder of an origin: whoever starts the batch holds it, with
/// ``Origin/accessing(_:)``, for as long as the batch runs.
actor ContentLoader {
    /// Cache that files on the web are fetched through.
    private let cache: Cache

    /// Files decoded during the life of the loader, whether finished or not.
    private var decodes: [DecodeKey: Task<any Sendable, any Error>] = [:]

    /// Where content is read from.
    let origin: Origin

    /// Create a loader.
    /// - Parameters:
    ///   - origin: Where content is read from.
    ///   - cache: Cache that files on the web are fetched through.
    init(origin: Origin, cache: Cache = .shared) {
        self.origin = origin
        self.cache = cache
    }

    /// Decode a file on disk, away from the loader so that files are decoded at the same time.
    /// - Parameters:
    ///   - type: Type to decode.
    ///   - fileURL: URL of the file on disk.
    /// - Returns: Decoded value.
    /// - Throws: An error if the file can't be read or decoded.
    @concurrent
    private nonisolated static func decode<File: Decodable & Sendable>(
        _ type: File.Type,
        from fileURL: URL,
    ) async throws -> File {
        try JSONDecoder().decode(type, from: Data(contentsOf: fileURL))
    }

    /// Start decoding a file, unless it has been already.
    /// - Parameters:
    ///   - type: Type to decode.
    ///   - path: Path of the file from the root of the origin.
    ///   - progress: Progress of fetching the file.
    /// - Returns: Task decoding the file, shared by everything that asks for the file as this type. Its value is
    ///   always of the type, and it throws ``ContentLoaderError`` if the file can't be read or decoded.
    /// - Throws: ``ContentLoaderError`` if the file can't be fetched.
    private func decode(
        _ type: (some Decodable & Sendable).Type,
        at path: String,
        progress: consuming Subprogress,
    ) async throws -> Task<any Sendable, any Error> {
        let key = DecodeKey(path: path, type: ObjectIdentifier(type))
        if let decode = decodes[key] {
            return decode
        }

        // Another caller may have started decoding the file while this one waited for it to be fetched.
        let fileURL = try await fileURL(at: path, progress: progress)
        let decode = decodes[key] ?? Task<any Sendable, any Error> {
            do {
                return try await Self.decode(type, from: fileURL)
            } catch {
                throw ContentLoaderError(path: path, underlyingError: error)
            }
        }
        decodes[key] = decode

        return decode
    }

    /// Returns the file on disk holding a file of the origin, fetching it if it is on the web.
    /// - Parameters:
    ///   - path: Path of the file from the root of the origin.
    ///   - progress: Progress of fetching the file.
    /// - Returns: URL of the file on disk.
    /// - Throws: ``ContentLoaderError`` if the origin has no such file, or it can't be fetched.
    private func fileURL(at path: String, progress: consuming Subprogress) async throws -> URL {
        guard let url = origin.dataURL(path: path) else {
            throw ContentLoaderError(path: path, underlyingError: CocoaError(.fileNoSuchFile))
        }

        if url.isFileURL {
            progress.start(totalCount: 1).complete(count: 1)
            return url
        }

        do {
            return try await cache.file(for: url, isImmutable: origin.isImmutable, progress: progress)
        } catch {
            throw ContentLoaderError(path: path, underlyingError: error)
        }
    }

    /// Load one kind of content.
    /// - Parameters:
    ///   - file: Kind of content, and the files that hold it.
    ///   - sources: Identifiers of the sources to load the content of.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Content by source identifier, in the order of its files. A source the files hold nothing for is
    ///   left out.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded.
    func load<File, Content>(
        _ file: ContentFile<File, Content>,
        sources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> [String: [Content]] {
        // The number of files isn't known until they have been found, which counts as one more.
        let manager = progress.start(totalCount: nil)
        let paths = try await paths(
            of: file.location,
            sources: sources,
            progress: manager.subprogress(assigningCount: 1),
        )
        manager.setCounts { _, total in total = paths.count + 1 }

        // Start decoding every file before waiting for any, so that they are decoded at the same time.
        var decodes: [Task<any Sendable, any Error>] = []
        for path in paths {
            try await decodes.append(decode(File.self, at: path, progress: manager.subprogress(assigningCount: 1)))
        }

        // A file is decoded under its type, so the value is always of it.
        var files: [File] = []
        for decode in decodes {
            try await files.append(decode.value as! File)
        }

        return files.reduce(into: [:]) { contents, decodedFile in
            for content in decodedFile[keyPath: file.contents] where sources.contains(content.source) {
                contents[content.source, default: []].append(content)
            }
        }
    }

    /// Returns the paths of the files holding one kind of content.
    /// - Parameters:
    ///   - location: Where the files are found.
    ///   - sources: Identifiers of the sources whose files are wanted.
    ///   - progress: Progress of finding the files.
    /// - Returns: Paths from the root of the origin, in the order of the source identifiers. A source that has no
    ///   file is left out.
    /// - Throws: ``ContentLoaderError`` if the index of the files can't be fetched, read or decoded.
    private func paths(
        of location: ContentFileLocation,
        sources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> [String] {
        switch location {
        case let .indexed(indexPath, basePath):
            // A file is decoded under its type, so the value is always of it.
            let index = try await decode(Index.self, at: indexPath, progress: progress).value as! Index
            return sources.sorted().compactMap { index.entries[$0] }.map { "\(basePath)/\($0)" }
        case let .shared(path):
            progress.start(totalCount: 1).complete(count: 1)
            return [path]
        }
    }
}

extension ContentLoader {
    /// What identifies a decoded file: one file may be decoded as more than one type.
    private struct DecodeKey: Equatable, Hashable, Sendable {
        /// Path of the file from the root of the origin.
        var path: String

        /// Type the file was decoded as.
        var type: ObjectIdentifier
    }
}
