//
//  Dungeon+Snapshot.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/26.
//

import CoreGraphics
import Foundation
import OrderedCollections
import SwiftData

extension Dungeon {
    /// Contents of a dungeon document, as read from disk or to be written to it.
    ///
    /// A value type so that documents are read and written away from the main actor.
    struct Snapshot: Sendable {
        /// Size of the grid.
        var gridSize = CGSize.square(50)

        /// Camera position, scale, and rotation for each role.
        var cameras = Cameras()

        /// Maps of the dungeon.
        var maps: OrderedDictionary<Key, Map> = [:]

        /// Tokens of the dungeon.
        var tokens: OrderedDictionary<Key, Token> = [:]

        /// Keys of the selected tokens.
        var selection: OrderedSet<Key> = []

        /// URL of the document package the snapshot was read from, or `nil` for a snapshot of a dungeon.
        var sourceURL: URL?

        /// URL of the file to save under each filename of the map and token assets.
        ///
        /// Set in a snapshot of a dungeon, to where each file was when the snapshot was taken.
        var assetURLs: [String: URL] = [:]
    }
}

/// Only the values saved in `Dungeon.json` are coded; the cameras, maps and tokens have files of their own.
extension Dungeon.Snapshot: Codable {
    enum CodingKeys: String, CodingKey {
        case gridSize
        case selection
        case cameras = "camera"
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        gridSize = try container.decode(CGSize.self, forKey: .gridSize)
        selection = try container.decode(OrderedSet<Dungeon.Key>.self, forKey: .selection)

        // Documents saved before the cameras had a file of their own hold them here.
        if let cameras = try container.decodeIfPresent(Dungeon.Cameras.self, forKey: .cameras) {
            self.cameras = cameras
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(gridSize, forKey: .gridSize)
        try container.encode(selection, forKey: .selection)
    }
}

extension Dungeon.Snapshot {
    /// Read the contents of a dungeon document.
    /// - Parameters:
    ///   - url: URL of the document package.
    ///   - modelContainer: Model container of the imported content, used to replace creatures that can't be decoded,
    ///     or `nil` to not replace them.
    /// - Throws: `CocoaError(.fileReadCorruptFile)` if the document is incomplete, a decoding error, or
    ///   ``Token/CreatureError`` if a creature can't be replaced.
    ///
    /// Only the JSON files are read; map and token files are checked for but not opened.
    ///
    /// Creatures saved by an older version of FifthEdition can't be decoded, and are replaced with the imported
    /// creature of the same name and source. The document isn't marked as edited, so it's saved with them at its next
    /// edit.
    ///
    /// A document saved before the assets shared a directory holds one for the maps and one for the tokens. Its
    /// assets have the URLs of their files there, since two of them can have the same preferred name.
    init(contentsOf url: URL, modelContainer: ModelContainer? = nil) throws {
        let decoder = JSONDecoder()
        if let modelContainer {
            decoder.userInfo[.modelContainer] = modelContainer
        }

        // Parse top-level data.
        self = try decoder.decode(Self.self, from: Dungeon.Path.dungeon.data(in: url))
        sourceURL = url

        // Cameras, which a document saved before they had a file of their own holds in the top-level data.
        if Dungeon.Path.cameras.exists(in: url) {
            cameras = try decoder.decode(Dungeon.Cameras.self, from: Dungeon.Path.cameras.data(in: url))
        }

        let hasAssetsDirectory = Dungeon.Path.assetsDir.exists(in: url)

        // Maps.
        maps = try decoder.decode(
            OrderedDictionary<Dungeon.Key, Map>.self,
            from: Dungeon.Path.maps.data(in: url),
        )
        for key in maps.keys {
            guard case let .filename(filename) = maps[key]?.asset else {
                throw CocoaError(.fileReadCorruptFile)
            }

            let directory = hasAssetsDirectory ? Dungeon.Path.assetsDir : Dungeon.Path.mapsDir
            let fileURL = directory.url(for: filename, in: url)
            guard FileManager.default.fileExists(atPath: fileURL.filePath) else {
                throw CocoaError(.fileReadCorruptFile)
            }

            if !hasAssetsDirectory {
                maps[key]?.asset = .url(fileURL)
            }
        }

        // Tokens.
        tokens = try decoder.decode(
            OrderedDictionary<Dungeon.Key, Token>.self,
            from: Dungeon.Path.tokens.data(in: url),
        )
        for key in tokens.keys {
            guard case let .filename(filename) = tokens[key]?.asset else {
                throw CocoaError(.fileReadCorruptFile)
            }

            let directory = hasAssetsDirectory ? Dungeon.Path.assetsDir : Dungeon.Path.tokensDir
            let fileURL = directory.url(for: filename, in: url)
            guard FileManager.default.fileExists(atPath: fileURL.filePath) else {
                throw CocoaError(.fileReadCorruptFile)
            }

            if !hasAssetsDirectory {
                tokens[key]?.asset = .url(fileURL)
            }
        }
    }

    /// Write the snapshot as a complete document package.
    /// - Parameter url: URL of the package to write, created if it doesn't exist.
    /// - Throws: An error if a file can't be encoded, written or copied.
    ///
    /// Map and token files are copied from ``assetURLs``, unless already present. The copies are clones where the
    /// file system supports it.
    func write(to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        try FileManager.default.createDirectory(
            at: Dungeon.Path.assetsDir.url(in: url),
            withIntermediateDirectories: true,
        )

        try Dungeon.Path.cameras.write(encoder.encode(cameras), in: url)
        try Dungeon.Path.dungeon.write(encoder.encode(self), in: url)
        try Dungeon.Path.maps.write(encoder.encode(maps), in: url)
        try Dungeon.Path.tokens.write(encoder.encode(tokens), in: url)

        for (filename, assetURL) in assetURLs {
            let fileURL = Dungeon.Path.assetsDir.url(for: filename, in: url)
            if !FileManager.default.fileExists(atPath: fileURL.filePath) {
                try FileManager.default.copyItem(at: assetURL, to: fileURL)
            }
        }
    }
}
