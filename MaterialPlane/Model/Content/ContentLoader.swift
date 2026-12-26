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

    /// Decode a file on disk with a configuration, away from the loader so that files are decoded at the same time.
    /// - Parameters:
    ///   - type: Type to decode.
    ///   - fileURL: URL of the file on disk.
    ///   - configuration: Configuration to decode with.
    /// - Returns: Decoded value.
    /// - Throws: An error if the file can't be read or decoded.
    @concurrent
    private nonisolated static func decode<File: DecodableWithConfiguration & Sendable>(
        _ type: File.Type,
        from fileURL: URL,
        configuration: File.DecodingConfiguration,
    ) async throws -> File where File.DecodingConfiguration: Sendable {
        try JSONDecoder().decode(type, from: Data(contentsOf: fileURL), configuration: configuration)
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
            of: File.location,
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

    /// Load one kind of content that may be copies of other content.
    ///
    /// A file whose content copies that of another source is decoded again once its parents are known. Parents are
    /// asked for from `parents` first, and the file of a source it has nothing for is read from the origin, which
    /// adds that source to what is returned.
    /// - Parameters:
    ///   - file: Kind of content, and the files that hold it.
    ///   - sources: Identifiers of the sources to load the content of.
    ///   - configuration: Configuration to start from, which holds the templates that copies may apply.
    ///   - parents: Returns a container of the content already known of the sources it is given, such as that of
    ///     sources imported earlier, or `nil` when nothing is known of them.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Content by source identifier, with every copy resolved. As well as the sources asked for, this
    ///   holds each source whose file had to be read for the parents in it. A source the files hold nothing for is
    ///   left out.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, including one
    ///   whose parents or templates can't be found, where the underlying error is `UnresolvedCopiesError`. Rethrows
    ///   the error of `parents`.
    func load<File, Content>(
        _ file: CopyingContentFile<File, Content>,
        sources: Set<String>,
        configuration: File.DecodingConfiguration = File.emptyConfiguration,
        parents: @Sendable (Set<String>) async throws -> File?,
        progress: consuming Subprogress,
    ) async throws -> [String: [Content]] {
        let manager = progress.start(totalCount: nil)
        var configuration = configuration
        var contents: [String: [Content]] = [:]

        // Sources whose parents have been looked for, and whose files are read, so that neither is done twice.
        var knownSources: Set<String> = []
        var readSources = sources

        var pendingSources = sources
        var pending: [String: URL] = [:]
        var read: Set<String> = []
        repeat {
            // Find the files of the sources added by the last round. Those of one file for every source are all
            // the same file.
            let paths = try await paths(
                of: File.location,
                sources: pendingSources,
                progress: manager.subprogress(assigningCount: 1),
            ).filter { !read.contains($0) }
            manager.setCounts { _, total in total = (total ?? 0) + paths.count + 1 }
            for path in paths {
                pending[path] = try await fileURL(at: path, progress: manager.subprogress(assigningCount: 1))
            }
            read.formUnion(paths)
            readSources.formUnion(pendingSources)

            // Decode every file that is still to resolve its copies, with the parents known so far.
            let decoded = try await withThrowingTaskGroup(of: (String, File?, UnresolvedCopiesError?).self) { group in
                for (path, fileURL) in pending {
                    group.addTask { [configuration] in
                        do {
                            let file = try await Self.decode(File.self, from: fileURL, configuration: configuration)
                            return (path, file, nil)
                        } catch let error as UnresolvedCopiesError {
                            return (path, nil, error)
                        } catch {
                            throw ContentLoaderError(path: path, underlyingError: error)
                        }
                    }
                }

                return try await group.reduce(into: [(String, File?, UnresolvedCopiesError?)]()) { $0.append($1) }
            }.sorted { $0.0 < $1.0 }

            // Keep the content of the files that resolved, which may be the parents the others lack.
            var unresolved: [String: UnresolvedCopiesError] = [:]
            for (path, decodedFile, error) in decoded {
                if let decodedFile {
                    decodedFile.addParents(to: &configuration)
                    for content in decodedFile[keyPath: file.contents] where readSources.contains(content.source) {
                        contents[content.source, default: []].append(content)
                    }
                    pending[path] = nil
                } else {
                    unresolved[path] = error
                }
            }

            // Look for the parents in sources that haven't been looked in, first among what is already known. Every
            // kind of content in a container is found in the same files, so their sources are looked in together.
            let missingSources = Set(unresolved.values.flatMap { $0.sources.values.joined() })
                .subtracting(readSources)
                .subtracting(knownSources)
            var foundSources: Set<String> = []
            if !missingSources.isEmpty, let known = try await parents(missingSources) {
                known.addParents(to: &configuration)
                foundSources = Set(File.collections.flatMap { $0.content(of: known) }.map(\.source))
            }
            knownSources.formUnion(missingSources)
            pendingSources = missingSources.subtracting(foundSources)

            // A round that resolves nothing and finds nowhere else to look can't be followed by a better one.
            if let (path, error) = unresolved.min(by: { $0.key < $1.key }),
               unresolved.count == decoded.count, foundSources.isEmpty, pendingSources.isEmpty
            {
                throw ContentLoaderError(path: path, underlyingError: error)
            }
        } while !pending.isEmpty

        return contents
    }

    /// Returns the metadata of the file of each source, for content that has one file for each source.
    ///
    /// The metadata of a file is where 5etools declares the other sources that its content depends on.
    /// - Parameters:
    ///   - location: Where the files are found.
    ///   - sources: Identifiers of the sources whose metadata is wanted.
    ///   - progress: Progress of the read, in files.
    /// - Returns: Metadata by source identifier. A source that has no file, or whose file has no metadata, is left
    ///   out, and so is every source when one file holds them all, since its metadata is not about any one of them.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded.
    func metadata(
        at location: ContentLocation,
        sources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> [String: Meta] {
        guard case let .indexed(indexPath, basePath) = location else {
            progress.start(totalCount: 1).complete(count: 1)
            return [:]
        }

        // The number of files isn't known until the index has been read, which counts as one more. A file is decoded
        // under its type, so the value is always of it.
        let manager = progress.start(totalCount: nil)
        let index = try await decode(Index.self, at: indexPath, progress: manager.subprogress(assigningCount: 1))
            .value as! Index
        let filenames = sources.sorted().compactMap { source in index.entries[source].map { (source, $0) } }
        manager.setCounts { _, total in total = filenames.count + 1 }

        // Start decoding every file before waiting for any, so that they are decoded at the same time.
        var decodes: [(String, Task<any Sendable, any Error>)] = []
        for (source, filename) in filenames {
            try await decodes.append((source, decode(
                Metadata.self,
                at: "\(basePath)/\(filename)",
                progress: manager.subprogress(assigningCount: 1),
            )))
        }

        var metadata: [String: Meta] = [:]
        for (source, decode) in decodes {
            if let meta = try await (decode.value as! Metadata).meta {
                metadata[source] = meta
            }
        }

        return metadata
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
        of location: ContentLocation,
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

/// Only the metadata of a file of content, whatever kind of content it holds.
private struct Metadata: Decodable, Sendable {
    enum CodingKeys: String, CodingKey {
        case meta = "_meta"
    }

    /// Metadata of the file, when it has any.
    var meta: Meta?
}
