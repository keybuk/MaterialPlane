//
//  Curator.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation

/// Keeper of the artwork of imported sources, such as the tokens of creatures and the covers of books.
///
/// Artwork is kept by its path from the root of the images of its origin, such as
/// `bestiary/tokens/XMM/Goblin Warrior.webp`, under one directory. A batch stages the files it fetches, and they
/// only take their places when it commits them, so a batch that fails leaves the artwork kept before as it was.
actor Curator {
    /// Directory that artwork is kept in.
    let directory: URL

    /// Directory that artwork is staged in, which is created when the first file is staged.
    private let stageDirectory = URL.temporaryDirectory
        .appending(path: "Artwork", directoryHint: .isDirectory)
        .appending(path: UUID().uuidString, directoryHint: .isDirectory)

    /// Paths of the artwork that is staged.
    private var stagedPaths: Set<String> = []

    /// Create a curator.
    /// - Parameter directory: Directory that artwork is kept in.
    init(directory: URL = .applicationSupportDirectory) {
        self.directory = directory
    }

    /// Move the staged artwork to its place, replacing what was kept there.
    /// - Throws: An error when a file can't be moved. Files moved before it stay in their places, and the rest stay
    ///   staged.
    func commit() throws {
        let fileManager = FileManager.default
        for path in stagedPaths.sorted() {
            let fileURL = directory.appending(path: path, directoryHint: .notDirectory)
            try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fileManager.fileExists(atPath: fileURL.filePath) {
                try fileManager.removeItem(at: fileURL)
            }
            try fileManager.moveItem(
                at: stageDirectory.appending(path: path, directoryHint: .notDirectory),
                to: fileURL,
            )
            stagedPaths.remove(path)
        }

        try? fileManager.removeItem(at: stageDirectory)
    }

    /// Remove the staged artwork, leaving what is kept as it was.
    func discard() {
        try? FileManager.default.removeItem(at: stageDirectory)
        stagedPaths = []
    }

    /// Returns whether artwork is kept or staged.
    /// - Parameter path: Path of the artwork.
    /// - Returns: `true` when there is a file for the artwork.
    func hasFile(at path: String) -> Bool {
        stagedPaths.contains(path)
            || FileManager.default.fileExists(
                atPath: directory.appending(path: path, directoryHint: .notDirectory).filePath,
            )
    }

    /// Remove artwork that is kept.
    ///
    /// Artwork that isn't kept, or that can't be removed, is passed over.
    /// - Parameter paths: Paths of the artwork.
    func remove(at paths: Set<String>) {
        // Paths come from the data of an origin, which mustn't be able to remove anything else.
        for path in paths where !path.split(separator: "/").contains("..") {
            try? FileManager.default.removeItem(at: directory.appending(path: path, directoryHint: .notDirectory))
        }
    }

    /// Stage a copy of a file as artwork, replacing one staged before.
    /// - Parameters:
    ///   - fileURL: File to copy.
    ///   - path: Path of the artwork.
    /// - Throws: An error when the path would leave the directory, or the file can't be copied.
    func stage(_ fileURL: URL, at path: String) throws {
        // Paths come from the data of an origin, which mustn't be able to write anywhere else.
        guard !path.split(separator: "/").contains("..") else {
            throw CocoaError(.fileWriteInvalidFileName)
        }

        let fileManager = FileManager.default
        let stagedURL = stageDirectory.appending(path: path, directoryHint: .notDirectory)
        try fileManager.createDirectory(at: stagedURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fileManager.fileExists(atPath: stagedURL.filePath) {
            try fileManager.removeItem(at: stagedURL)
        }
        try fileManager.copyItem(at: fileURL, to: stagedURL)
        stagedPaths.insert(path)
    }
}
