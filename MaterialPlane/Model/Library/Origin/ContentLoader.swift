//
//  ContentLoader.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

/// Loads the content of an origin, one container at a time.
///
/// A loader is made for one batch of work and then dropped. While it lasts, a file is fetched and decoded once however
/// often it is asked for. Files on the web are fetched through a ``Cache``, and files on this Mac are read where they
/// are.
///
/// The loader doesn't ask for access to the folder of an origin: whoever starts the batch holds it, with
/// ``Origin/accessing(isolation:_:)``, for as long as the batch runs.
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
        try await decode(type, at: path, progress: progress) { fileURL in
            try await Self.decode(type, from: fileURL)
        }
    }

    /// Start decoding a file with the editions of its sources, unless it has been already.
    ///
    /// A file is decoded once, so the editions are those of whoever asks for it first.
    /// - Parameters:
    ///   - type: Type to decode.
    ///   - path: Path of the file from the root of the origin.
    ///   - editions: Editions of the sources of the origin.
    ///   - progress: Progress of fetching the file.
    /// - Returns: Task decoding the file, shared by everything that asks for the file as this type. Its value is
    ///   always of the type, and it throws ``ContentLoaderError`` if the file can't be read or decoded.
    /// - Throws: ``ContentLoaderError`` if the file can't be fetched.
    private func decode(
        _ type: (some PublishedContentContainer).Type,
        at path: String,
        editions: SourceEditions,
        progress: consuming Subprogress,
    ) async throws -> Task<any Sendable, any Error> {
        try await decode(type, at: path, progress: progress) { fileURL in
            try await Self.decode(type, from: fileURL, configuration: editions)
        }
    }

    /// Start decoding a file, unless it has been already.
    /// - Parameters:
    ///   - type: Type to decode.
    ///   - path: Path of the file from the root of the origin.
    ///   - progress: Progress of fetching the file.
    ///   - operation: Decodes the file on disk as the type.
    /// - Returns: Task decoding the file, shared by everything that asks for the file as this type. Its value is
    ///   always of the type, and it throws ``ContentLoaderError`` if the file can't be read or decoded.
    /// - Throws: ``ContentLoaderError`` if the file can't be fetched.
    private func decode(
        _ type: any Sendable.Type,
        at path: String,
        progress: consuming Subprogress,
        operation: @escaping @Sendable (URL) async throws -> any Sendable,
    ) async throws -> Task<any Sendable, any Error> {
        let key = DecodeKey(path: path, type: ObjectIdentifier(type))
        if let decode = decodes[key] {
            return decode
        }

        // Another caller may have started decoding the file while this one waited for it to be fetched.
        let fileURL = try await fileURL(at: path, progress: progress)
        let decode = decodes[key] ?? Task<any Sendable, any Error> {
            do {
                return try await operation(fileURL)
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
        try await fileURL(for: origin.dataURL(path: path), at: path, progress: progress)
    }

    /// Returns the file on disk holding the contents of a URL, fetching it if it is on the web.
    /// - Parameters:
    ///   - url: URL of the file, or `nil` when the origin has no such file.
    ///   - path: Path of the file, to report an error with.
    ///   - progress: Progress of fetching the file.
    /// - Returns: URL of the file on disk.
    /// - Throws: ``ContentLoaderError`` if the origin has no such file, or it can't be fetched, or
    ///   `CancellationError` when the task is cancelled.
    private func fileURL(for url: URL?, at path: String, progress: consuming Subprogress) async throws -> URL {
        // A load is many files, so one that is cancelled stops before the next of them.
        try Task.checkCancellation()

        guard let url else {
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

    /// Load the catalog of what the origin offers, from the indexes of 5etools.
    /// - Parameter progress: Progress of the load, in files.
    /// - Returns: Catalog of the sources of the origin.
    /// - Throws: ``ContentLoaderError`` for the first index that can't be fetched, read or decoded.
    func catalog(progress: consuming Subprogress) async throws -> Catalog {
        let manager = progress.start(totalCount: 4)

        // Start decoding the larger indexes before waiting for any, so that they are decoded at the same time.
        let changelog = try await decode(
            Changelog.self,
            at: Changelog.jsonPath,
            progress: manager.subprogress(assigningCount: 1),
        )
        let searchIndex = try await decode(
            SearchIndex.self,
            at: SearchIndex.jsonPath,
            progress: manager.subprogress(assigningCount: 1),
        )
        let books = try await load(Books.self, sources: [], progress: manager.subprogress(assigningCount: 1))
        let adventures = try await load(Adventures.self, sources: [], progress: manager.subprogress(assigningCount: 1))

        // A file is decoded under its type, so the value is always of it.
        return try await Catalog(
            origin: origin,
            changelog: changelog.value as! Changelog,
            books: Books(books.flatMap(\.books)),
            adventures: Adventures(adventures.flatMap(\.adventures)),
            unlistedSources: UnlistedSources(),
            searchIndex: searchIndex.value as! SearchIndex,
        )
    }

    /// Returns the version of all of the content of the origin, from the changelog of 5etools.
    ///
    /// Only the changelog is read, so this is how to learn whether an origin has changed without reading its catalog.
    /// - Parameter progress: Progress of fetching the changelog.
    /// - Returns: Version of the latest release, or `nil` when the changelog lists none.
    /// - Throws: ``ContentLoaderError`` if the changelog can't be fetched, read or decoded.
    func version(progress: consuming Subprogress) async throws -> String? {
        // A file is decoded under its type, so the value is always of it.
        let changelog = try await decode(Changelog.self, at: Changelog.jsonPath, progress: progress).value as! Changelog
        return changelog.latest?.version
    }

    /// Returns the file on disk holding an image, fetching it if it is on the web.
    ///
    /// The file of a folder is used where it is, and may not exist. The file of anywhere else is in the cache, which
    /// may remove it once it hasn't been asked for in a while, so copy it to keep it.
    /// - Parameters:
    ///   - href: Image, as a path from the root of the images of the origin, or the URL of an image anywhere.
    ///   - progress: Progress of fetching the file.
    /// - Returns: URL of the file on disk.
    /// - Throws: ``ContentLoaderError`` if the origin has no such image, or it can't be fetched.
    func imageFile(for href: MediaHref, progress: consuming Subprogress) async throws -> URL {
        switch href {
        case let .path(path):
            try await fileURL(for: origin.imageURL(path: path), at: path, progress: progress)
        case let .url(url):
            try await fileURL(for: url, at: url.absoluteString, progress: progress)
        }
    }

    /// Load one file of a container that is decoded with other content, such as the text of a book.
    ///
    /// The container isn't kept, so loading the file again decodes it again.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - path: Path of the file from the root of the origin.
    ///   - configuration: Content that the file is decoded with.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Container decoded from the file.
    /// - Throws: ``ContentLoaderError`` when the file can't be fetched, read or decoded.
    func load<Container: DecodableWithConfiguration & Sendable>(
        _ type: Container.Type,
        at path: String,
        configuration: Container.DecodingConfiguration,
        progress: consuming Subprogress,
    ) async throws -> Container where Container.DecodingConfiguration: Sendable {
        let fileURL = try await fileURL(at: path, progress: progress)
        do {
            return try await Self.decode(type, from: fileURL, configuration: configuration)
        } catch {
            throw ContentLoaderError(path: path, underlyingError: error)
        }
    }

    /// Load the files of a container of books or adventures, which say which edition every other source is for.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - sources: Identifiers of the sources to load the files of.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Container decoded from each file, in the order of the source identifiers. A source that has no file
    ///   is left out. One file for every source is returned whole, with the content of the sources that weren't asked
    ///   for.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded.
    func load<Container: ContentContainer & Decodable>(
        _ type: Container.Type,
        sources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> [Container] {
        // The number of files isn't known until they have been found, which counts as one more.
        let manager = progress.start(totalCount: nil)
        let paths = try await paths(of: type, sources: sources, progress: manager.subprogress(assigningCount: 1))
        manager.setCounts { _, total in total = paths.count + 1 }

        // Start decoding every file before waiting for any, so that they are decoded at the same time.
        var decodes: [Task<any Sendable, any Error>] = []
        for path in paths {
            try await decodes.append(decode(type, at: path, progress: manager.subprogress(assigningCount: 1)))
        }

        // A file is decoded under its type, so the value is always of it.
        var containers: [Container] = []
        for decode in decodes {
            try await containers.append(decode.value as! Container)
        }

        return containers
    }

    /// Load the files of a container.
    ///
    /// A container whose content may be copies of other content is loaded with
    /// ``loadResolvingCopies(_:sources:configuration:progress:)`` instead.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - sources: Identifiers of the sources to load the files of.
    ///   - editions: Editions of the sources of the origin, which the content of each takes.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Container decoded from each file, in the order of the source identifiers. A source that has no file
    ///   is left out. One file for every source is returned whole, with the content of the sources that weren't asked
    ///   for.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded.
    func load<Container: PublishedContentContainer>(
        _ type: Container.Type,
        sources: Set<String>,
        editions: SourceEditions,
        progress: consuming Subprogress,
    ) async throws -> [Container] {
        // The number of files isn't known until they have been found, which counts as one more.
        let manager = progress.start(totalCount: nil)
        let paths = try await paths(of: type, sources: sources, progress: manager.subprogress(assigningCount: 1))
        manager.setCounts { _, total in total = paths.count + 1 }

        // Start decoding every file before waiting for any, so that they are decoded at the same time.
        var decodes: [Task<any Sendable, any Error>] = []
        for path in paths {
            try await decodes.append(decode(
                type,
                at: path,
                editions: editions,
                progress: manager.subprogress(assigningCount: 1),
            ))
        }

        // A file is decoded under its type, so the value is always of it.
        var containers: [Container] = []
        for decode in decodes {
            try await containers.append(decode.value as! Container)
        }

        return containers
    }

    /// Load the files of a container whose content may be copies of other content.
    ///
    /// A copy takes what it leaves out from its parent, which may be in the file of another source. Each file that
    /// decodes adds its content to the configuration, and the files that needed more are decoded again with it, until
    /// every one has decoded or none of those left can. Only the files of the sources asked for are read, so parents
    /// from anywhere else are given in the configuration.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - sources: Identifiers of the sources to load the files of.
    ///   - configuration: Configuration to start from, which holds the editions of the sources of the origin, the
    ///     templates that copies may apply and the parents that are already known, such as those of sources imported
    ///     earlier.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Container decoded from each file with every copy resolved, in the order of the source identifiers.
    ///   A source that has no file is left out. One file for every source is returned whole, with the content of the
    ///   sources that weren't asked for.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, including one
    ///   whose parents or templates are in neither the files nor the configuration, where the underlying error is
    ///   `UnresolvedCopiesError`.
    func loadResolvingCopies<Container: CopyableContentContainer>(
        _ type: Container.Type,
        sources: Set<String>,
        configuration: Container.DecodingConfiguration,
        progress: consuming Subprogress,
    ) async throws -> [Container] {
        // The number of files isn't known until they have been found, which counts as one more.
        let manager = progress.start(totalCount: nil)
        let paths = try await paths(of: type, sources: sources, progress: manager.subprogress(assigningCount: 1))
        manager.setCounts { _, total in total = paths.count + 1 }

        var pending: [String: URL] = [:]
        for path in paths {
            pending[path] = try await fileURL(at: path, progress: manager.subprogress(assigningCount: 1))
        }

        var configuration = configuration
        var containers: [String: Container] = [:]
        while !pending.isEmpty {
            // Decode every file that is still to resolve its copies, with the parents known so far.
            let decoded = try await withThrowingTaskGroup(
                of: (String, Container?, UnresolvedCopiesError?).self,
            ) { group in
                for (path, fileURL) in pending {
                    group.addTask { [configuration] in
                        do {
                            let container = try await Self.decode(type, from: fileURL, configuration: configuration)
                            return (path, container, nil)
                        } catch let error as UnresolvedCopiesError {
                            return (path, nil, error)
                        } catch {
                            throw ContentLoaderError(path: path, underlyingError: error)
                        }
                    }
                }

                return try await group.reduce(into: [(String, Container?, UnresolvedCopiesError?)]()) {
                    $0.append($1)
                }
            }.sorted { $0.0 < $1.0 }

            // Keep the files that resolved, whose content may be the parents the others lack.
            var unresolved: [String: UnresolvedCopiesError] = [:]
            for (path, container, error) in decoded {
                if let container {
                    container.addParents(to: &configuration)
                    containers[path] = container
                    pending[path] = nil
                } else {
                    unresolved[path] = error
                }
            }

            // A round that resolves nothing can't be followed by a better one.
            if let (path, error) = unresolved.min(by: { $0.key < $1.key }), unresolved.count == decoded.count {
                throw ContentLoaderError(path: path, underlyingError: error)
            }
        }

        return paths.compactMap { containers[$0] }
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

    /// Returns the paths of the files of a container.
    ///
    /// Some of the collections of a container are in files of their own, such as the lore about creatures, and each
    /// of those files decodes to the container too.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - sources: Identifiers of the sources whose files are wanted.
    ///   - progress: Progress of finding the files.
    /// - Returns: Paths from the root of the origin, those of each place the collections are found in turn, in the
    ///   order of the source identifiers. A source that has no file is left out.
    /// - Throws: ``ContentLoaderError`` if an index of the files can't be fetched, read or decoded.
    private func paths<Container: ContentContainer>(
        of _: Container.Type,
        sources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> [String] {
        let locations = Container.collections.map(\.location).reduce(into: [ContentLocation]()) { locations, location in
            if !locations.contains(location) {
                locations.append(location)
            }
        }

        let manager = progress.start(totalCount: locations.count)
        var paths: [String] = []
        for location in locations {
            try await paths.append(contentsOf: self.paths(
                of: location,
                sources: sources,
                progress: manager.subprogress(assigningCount: 1),
            ))
        }

        return paths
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
