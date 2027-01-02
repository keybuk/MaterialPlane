//
//  Dungeon+Path.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation

extension Dungeon {
    /// Files and directories within a dungeon document package.
    enum Path: String {
        /// Directory holding the image and video files of the maps and tokens.
        case assetsDir = "Assets"

        /// File holding the cameras.
        case cameras = "Cameras.json"

        /// File holding the grid size and selection.
        ///
        /// Documents saved by earlier versions hold the cameras here too.
        case dungeon = "Dungeon.json"

        /// File holding the maps.
        case maps = "Maps.json"

        /// Directory holding the image and video files of the maps, in documents saved by earlier versions.
        case mapsDir = "Maps"

        /// File holding the tokens.
        case tokens = "Tokens.json"

        /// Directory holding the image files of the tokens, in documents saved by earlier versions.
        case tokensDir = "Tokens"
    }
}

extension Dungeon.Path {
    /// Whether this is a directory, rather than a file.
    var isDirectory: Bool {
        switch self {
        case .cameras, .dungeon, .maps, .tokens: false
        case .assetsDir, .mapsDir, .tokensDir: true
        }
    }

    /// Returns the contents of this file within a document package.
    /// - Parameter packageURL: URL of the document package.
    /// - Returns: Contents of the file.
    /// - Throws: `CocoaError(.fileReadCorruptFile)` if the file can't be read.
    func data(in packageURL: URL) throws -> Data {
        guard let data = try? Data(contentsOf: url(in: packageURL)) else {
            throw CocoaError(.fileReadCorruptFile)
        }

        return data
    }

    /// Returns whether this file or directory exists within a document package.
    /// - Parameter packageURL: URL of the document package.
    /// - Returns: `true` if it exists.
    func exists(in packageURL: URL) -> Bool {
        FileManager.default.fileExists(atPath: url(in: packageURL).filePath)
    }

    /// Returns the URL of a file within this directory of a document package.
    /// - Parameters:
    ///   - filename: Name of the file.
    ///   - packageURL: URL of the document package.
    /// - Returns: URL of the file, which might not exist.
    func url(for filename: String, in packageURL: URL) -> URL {
        url(in: packageURL).appending(path: filename, directoryHint: .notDirectory)
    }

    /// Returns the URL of this file or directory within a document package.
    /// - Parameter packageURL: URL of the document package.
    /// - Returns: URL of the file or directory, which might not exist.
    func url(in packageURL: URL) -> URL {
        packageURL.appending(path: rawValue, directoryHint: isDirectory ? .isDirectory : .notDirectory)
    }

    /// Write the contents of this file within a document package.
    /// - Parameters:
    ///   - data: Contents of the file.
    ///   - packageURL: URL of the document package.
    /// - Throws: An error if the file can't be written.
    func write(_ data: Data, in packageURL: URL) throws {
        try data.write(to: url(in: packageURL))
    }
}
