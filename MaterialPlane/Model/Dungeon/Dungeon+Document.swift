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
//     ├── Assets/          ← image and video files of the maps and tokens
//     ├── Cameras.json     ← camera of each role
//     ├── Dungeon.json     ← grid size, selection
//     ├── Maps.json        ← maps, each naming a file in Assets/
//     └── Tokens.json      ← tokens, each naming a file in Assets/
//
// SwiftUI hands the writer a new, temporary directory for every save and autosave, then moves the result into place.
// The directory never contains the files from the previous save, so each write produces the complete package.
//
// Cameras have a file of their own so that moving around the dungeon doesn't change the file holding everything else.
// Documents saved before they did hold the cameras in Dungeon.json, and are still read.
//
// SwiftUI doesn't tell the document when a save is complete. The writer notes what it wrote, and the assets in the
// dungeon are replaced by assets for the files in the document once those can be found there.
//
// Map and token files keep the names of their original files. A file that shares its name with a different one is
// numbered to keep them apart, "Goblin.webp" and "Goblin~2.webp", and keeps that number from then on.
//
// Documents saved before the assets shared a directory hold one for the maps and one for the tokens, and are still
// read. Their files are staged when the document is opened, since the next save won't have those directories.

extension Dungeon: Document {
    nonisolated static let readableContentTypes: [UTType] = [.dungeon]

    /// Replace the dungeon with the contents of a document.
    /// - Parameters:
    ///   - snapshot: Contents of the document.
    ///   - previous: Contents previously applied, which is unused.
    ///
    /// This is called when a document is opened, and again on an already open dungeon when a previous version is
    /// restored, so it replaces everything.
    func apply(snapshot: sending Snapshot, previous _: sending Snapshot?) async throws {
        readSourceURL = snapshot.sourceURL
        gridSize = snapshot.gridSize
        cameras = snapshot.cameras
        // The scene may already be showing the dungeon, and only moves its camera node to pending values.
        for role: Role in [.dungeonMaster, .player] {
            cameras.update(role) { camera in
                camera.pendingPosition = snapshot.cameras[role].position
                camera.pendingScale = snapshot.cameras[role].scale
                camera.pendingRotation = snapshot.cameras[role].rotation
            }
        }
        maps = try snapshot.maps.mapValues { map in
            var map = map
            if let asset = map.asset, case .url = asset {
                map.asset = try Quartermaster.shared.stage(asset)
            }
            return map
        }
        tokens = try snapshot.tokens.mapValues { token in
            var token = token
            if let asset = token.asset, case .url = asset {
                token.asset = try Quartermaster.shared.stage(asset)
            }
            return token
        }
        selection = snapshot.selection
    }

    /// Returns the reader for the dungeon document.
    /// - Parameter configuration: Configuration of the read, which is unused.
    /// - Returns: The dungeon, which reads its own documents.
    nonisolated func reader(configuration _: sending ReadConfiguration) -> sending Dungeon {
        self
    }

    /// Take a snapshot of the dungeon to save.
    /// - Parameter contentType: Content type to save as, which must be `.dungeon`.
    /// - Returns: Snapshot of the dungeon.
    /// - Throws: `CocoaError(.fileNoSuchFile)` if the file of a map or token can't be found, since saving without
    ///   it would lose it for good.
    ///
    /// The filenames of the map and token assets are worked out for this save. The snapshot refers to each by that
    /// filename, and has the URL its file is copied from.
    func snapshot(contentType: UTType) async throws -> sending Snapshot {
        guard contentType == .dungeon else {
            preconditionFailure("snapshot(contentType:) called with unexpected \(contentType.identifier)")
        }

        let filenames = try nameAssets()

        var snapshot = Snapshot(gridSize: gridSize, cameras: cameras, selection: selection)
        for (asset, filename) in filenames {
            guard let url = resolve(asset)?.url else {
                throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: asset.name])
            }

            snapshot.assetURLs[filename] = url
        }

        snapshot.maps = maps.mapValues { map in
            var map = map
            if let asset = map.asset, let filename = filenames[asset] {
                map.asset = .filename(filename)
            }
            return map
        }
        snapshot.tokens = tokens.mapValues { token in
            var token = token
            if let asset = token.asset, let filename = filenames[asset] {
                token.asset = .filename(filename)
            }
            return token
        }

        return snapshot
    }

    /// Returns the writer for the dungeon document.
    /// - Parameter configuration: Configuration of the write, which is unused.
    /// - Returns: The dungeon, which writes its own documents.
    nonisolated func writer(configuration _: sending WriteConfiguration) -> sending Dungeon {
        self
    }
}

extension Dungeon: DocumentReader {
    /// Read the contents of a dungeon document.
    /// - Parameters:
    ///   - source: URL of the document package.
    ///   - progress: Progress of the read, which isn't reported.
    /// - Returns: Contents of the document.
    /// - Throws: `CocoaError(.fileReadCorruptFile)` if the document is incomplete, or a decoding error.
    @concurrent
    func read(from source: URL, progress _: consuming Subprogress) async throws -> sending Snapshot {
        try Snapshot(contentsOf: source, modelContainer: modelContainer)
    }
}

extension Dungeon: DocumentWriter {
    /// Write a snapshot of a dungeon document.
    /// - Parameters:
    ///   - snapshot: Snapshot to write.
    ///   - destination: URL of the package to write.
    ///   - previous: Snapshot previously written, which is unused.
    ///   - progress: Progress of the write, which isn't reported.
    /// - Throws: An error if a file can't be encoded, written or copied.
    @concurrent
    func write(
        snapshot: sending Snapshot,
        to destination: URL,
        previous _: sending Snapshot?,
        progress _: consuming Subprogress,
    ) async throws {
        let assetURLs = snapshot.assetURLs
        try snapshot.write(to: destination)
        await didWrite(assetURLs: assetURLs)
    }
}
