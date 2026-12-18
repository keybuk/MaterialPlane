//
//  TemporaryPackage.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/18/26.
//

import Foundation
@testable import MaterialPlane

/// Dungeon document package in a temporary directory, removed when the test is done with it.
final class TemporaryPackage {
    let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).dungeon", directoryHint: .isDirectory)

    /// Write a package containing only the parts given.
    init(
        assetFiles: [String: URL]? = nil,
        cameras: Data? = nil,
        dungeon: Data? = nil,
        maps: Data? = nil,
        mapFiles: [String: URL]? = nil,
        tokens: Data? = nil,
        tokenFiles: [String: URL]? = nil,
    ) throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)

        try cameras?.write(to: url.appending(path: Dungeon.Path.cameras.rawValue))
        try dungeon?.write(to: url.appending(path: Dungeon.Path.dungeon.rawValue))
        try maps?.write(to: url.appending(path: Dungeon.Path.maps.rawValue))
        try tokens?.write(to: url.appending(path: Dungeon.Path.tokens.rawValue))

        for (path, files) in [
            (Dungeon.Path.assetsDir, assetFiles),
            (Dungeon.Path.mapsDir, mapFiles),
            (Dungeon.Path.tokensDir, tokenFiles),
        ] {
            guard let files else { continue }

            let directoryURL = url.appending(path: path.rawValue, directoryHint: .isDirectory)
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            for (filename, fileURL) in files {
                try fileManager.copyItem(at: fileURL, to: directoryURL.appending(path: filename))
            }
        }
    }

    /// Reserve a URL for a package without writing anything there.
    init() {}

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func url(_ path: Dungeon.Path, _ filename: String? = nil) -> URL {
        let pathURL = url.appending(path: path.rawValue)
        return filename.map { pathURL.appending(path: $0) } ?? pathURL
    }
}
