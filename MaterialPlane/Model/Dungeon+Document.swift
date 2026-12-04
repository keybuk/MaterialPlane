//
//  Dungeon+Document.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Foundation
import OrderedCollections
import SwiftUI
import UniformTypeIdentifiers

// A dungeon document is a package:
//
//     Example.dungeon/
//     ├── Dungeon.json     ← grid size, cameras, selection
//     ├── Maps.json        ← maps, each naming a file in Maps/
//     ├── Maps/
//     ├── Tokens.json      ← tokens, each naming a file in Tokens/
//     └── Tokens/
//
// SwiftUI hands the writer a new, temporary directory for every save and autosave, then moves the result into place.
// The directory never contains the files from the previous save, so each write produces the complete package.
//
// Map and token files keep the names of their original files. Different files with the same name are numbered to keep
// them apart, "Goblin.webp" and "Goblin~2.webp", and that numbering is worked out again on every save.

extension Dungeon: Document {
    nonisolated static let readableContentTypes: [UTType] = [.dungeon]

    enum Path: String {
        case dungeon = "Dungeon.json"
        case maps = "Maps.json"
        case mapsDir = "Maps"
        case tokens = "Tokens.json"
        case tokensDir = "Tokens"
    }

    // MARK: Reading

    /// Contents of a dungeon document, as read from disk.
    struct Contents: Sendable {
        var state: State
        var maps: OrderedDictionary<Key, Map>
        var tokens: OrderedDictionary<Key, Token>

        /// URL of the document package the contents were read from.
        var sourceURL: URL
    }

    struct Reader: DocumentReader {
        @concurrent
        func read(from source: URL, progress _: consuming Subprogress) async throws -> sending Contents {
            try Dungeon.contents(of: source)
        }
    }

    nonisolated func reader(configuration _: sending ReadConfiguration) -> sending Reader {
        Reader()
    }

    /// Read the contents of a dungeon document.
    /// - Parameter url: URL of the document package.
    /// - Returns: Contents of the document.
    ///
    /// Only the JSON files are read; map and token files are checked for but not opened.
    nonisolated static func contents(of url: URL) throws -> Contents {
        let fileManager = FileManager.default

        func data(at path: Path) throws -> Data {
            guard let data = try? Data(contentsOf: url.appending(path: path.rawValue, directoryHint: .notDirectory))
            else {
                throw CocoaError(.fileReadCorruptFile)
            }

            return data
        }

        func assetExists(_ asset: Asset?, in path: Path) -> Bool {
            guard let asset else { return false }

            let assetURL = url
                .appending(path: path.rawValue, directoryHint: .isDirectory)
                .appending(path: asset.filename, directoryHint: .notDirectory)
            return fileManager.fileExists(atPath: assetURL.filePath)
        }

        func directoryExists(at path: Path) -> Bool {
            var isDirectory: ObjCBool = false
            return fileManager.fileExists(
                atPath: url.appending(path: path.rawValue, directoryHint: .isDirectory).filePath,
                isDirectory: &isDirectory,
            ) && isDirectory.boolValue
        }

        let decoder = JSONDecoder()

        // Parse top-level data.
        let state = try decoder.decode(State.self, from: data(at: .dungeon))

        // Maps.
        let maps = try decoder.decode(OrderedDictionary<Key, Map>.self, from: data(at: .maps))
        guard directoryExists(at: .mapsDir),
              maps.values.allSatisfy({ assetExists($0.asset, in: .mapsDir) })
        else {
            throw CocoaError(.fileReadCorruptFile)
        }

        // Tokens.
        let tokens = try decoder.decode(OrderedDictionary<Key, Token>.self, from: data(at: .tokens))
        guard directoryExists(at: .tokensDir),
              tokens.values.allSatisfy({ assetExists($0.asset, in: .tokensDir) })
        else {
            throw CocoaError(.fileReadCorruptFile)
        }

        return Contents(state: state, maps: maps, tokens: tokens, sourceURL: url)
    }

    /// Replace the dungeon with the contents of a document.
    ///
    /// This is called when a document is opened, and again on an already open dungeon when a previous version is
    /// restored, so it replaces everything.
    func apply(snapshot: sending Contents, previous _: sending Contents?) async throws {
        state = snapshot.state
        maps = snapshot.maps
        tokens = snapshot.tokens
        readSourceURL = snapshot.sourceURL
    }

    // MARK: Writing

    /// Snapshot of the dungeon, ready to be written to disk.
    struct Snapshot: Sendable {
        let dungeonData: Data
        let mapsData: Data
        let tokensData: Data

        /// URL of each map file when the snapshot was taken, by the filename to save it as.
        let mapSources: [String: URL]

        /// URL of each token file when the snapshot was taken, by the filename to save it as.
        let tokenSources: [String: URL]
    }

    struct Writer: DocumentWriter {
        @concurrent
        func write(
            snapshot: sending Snapshot,
            to destination: URL,
            previous _: sending Snapshot?,
            progress _: consuming Subprogress,
        ) async throws {
            try Dungeon.write(snapshot, to: destination)
        }
    }

    nonisolated func writer(configuration _: sending WriteConfiguration) -> sending Writer {
        Writer()
    }

    /// Take a snapshot of the dungeon to save.
    ///
    /// The filenames of the map and token assets are worked out for this save, and updated in the dungeon.
    func snapshot(contentType: UTType) async throws -> sending Snapshot {
        guard contentType == .dungeon else {
            preconditionFailure("snapshot(contentType:) called with unexpected \(contentType.identifier)")
        }

        // Name the assets first, since the filenames are part of what's encoded.
        let mapSources = try nameAssets(of: &maps, at: \.asset, in: .mapsDir)
        let tokenSources = try nameAssets(of: &tokens, at: \.asset, in: .tokensDir)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return try Snapshot(
            dungeonData: encoder.encode(state),
            mapsData: encoder.encode(maps),
            tokensData: encoder.encode(tokens),
            mapSources: mapSources,
            tokenSources: tokenSources,
        )
    }

    /// Give the assets of maps or tokens the filenames they'll be saved under.
    /// - Parameters:
    ///   - values: Maps or tokens, whose assets are updated with their filenames.
    ///   - keyPath: Key path of the asset.
    ///   - directory: Directory within the document package that holds the assets.
    /// - Returns: Current URL of each file to save, by the filename to save it as.
    ///
    /// Assets that are found at the same URL are the same file, and share a filename. A file keeps the name of its
    /// original where it can; different files with the same name are numbered in the order they're found, ignoring
    /// any numbering from the previous save.
    ///
    /// Throws if a file can't be found, since saving without it would lose it for good.
    private func nameAssets<Value>(
        of values: inout OrderedDictionary<Key, Value>,
        at keyPath: WritableKeyPath<Value, Asset?>,
        in directory: Path,
    ) throws -> [String: URL] {
        var sources: [String: URL] = [:]
        var filenames: [URL: String] = [:]
        var usedFilenames: Set<String> = []
        var stagedURLs: [URL: URL] = [:]

        for key in values.keys {
            guard let asset = values[key]?[keyPath: keyPath] else { continue }
            guard let url = url(for: asset, in: directory)?.standardizedFileURL else {
                throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: asset.filename])
            }

            let filename: String
            if let sharedFilename = filenames[url] {
                filename = sharedFilename
            } else {
                filename = Asset.uniqueFilename(asset.preferredFilename, among: usedFilenames)
                filenames[url] = filename
                usedFilenames.insert(filename.lowercased())
                sources[filename] = url
            }

            // An asset that's changing filename can't be found in the saved document by name any more, neither
            // before the new package replaces it nor if the save fails, so give it a source to use instead.
            if filename != asset.filename, var renamedAsset = parked(asset, in: directory, stagedURLs: &stagedURLs) {
                renamedAsset.filename = filename
                values[key]?[keyPath: keyPath] = renamedAsset
            }
        }

        return sources
    }

    /// Write a snapshot of a dungeon as a complete document package.
    /// - Parameters:
    ///   - snapshot: The document snapshot to save.
    ///   - url: URL of the package to write, created if it doesn't exist.
    ///
    /// Map and token files are copied from where they were when the snapshot was taken, unless already present.
    /// The copies are clones where the file system supports it.
    nonisolated static func write(_ snapshot: Snapshot, to url: URL) throws {
        let fileManager = FileManager.default

        func write(_ data: Data, to path: Path) throws {
            try data.write(to: url.appending(path: path.rawValue, directoryHint: .notDirectory))
        }

        func copy(_ sources: [String: URL], to path: Path) throws {
            let directoryURL = url.appending(path: path.rawValue, directoryHint: .isDirectory)
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)

            for (filename, sourceURL) in sources {
                let assetURL = directoryURL.appending(path: filename, directoryHint: .notDirectory)
                if !fileManager.fileExists(atPath: assetURL.filePath) {
                    try fileManager.copyItem(at: sourceURL, to: assetURL)
                }
            }
        }

        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)

        try write(snapshot.dungeonData, to: .dungeon)
        try write(snapshot.mapsData, to: .maps)
        try copy(snapshot.mapSources, to: .mapsDir)
        try write(snapshot.tokensData, to: .tokens)
        try copy(snapshot.tokenSources, to: .tokensDir)
    }
}
