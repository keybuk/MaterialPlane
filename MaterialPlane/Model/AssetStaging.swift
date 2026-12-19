//
//  AssetStaging.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation
import Synchronization

/// Temporary directory holding the files of assets that aren't in a saved document yet.
///
/// Files are staged when imported from outside the sandbox, pasted, or removed from a document while undo could still
/// bring them back. Saving a document copies the files it uses into its package.
///
/// Staging keeps a record of the files it has copied, and gives out the copy already made when asked to stage the
/// same file again, so that assets sharing a file go on sharing one once staged.
final class AssetStaging: Sendable {
    /// Directory containing the staging directories of every run of the app.
    static let root = URL.temporaryDirectory.appending(path: "Staging", directoryHint: .isDirectory)

    /// Staging directory for this run of the app, shared by every document.
    static let shared = AssetStaging(directory: root.appending(path: UUID().uuidString, directoryHint: .isDirectory))

    /// Directory that files are staged in.
    let directory: URL

    /// Staged copies already made, by the file they were copied from.
    private let stagedURLs = Mutex<[FileIdentifier: URL]>([:])

    /// Create a staging directory.
    /// - Parameter directory: Directory that files are staged in, which is created when the first file is staged.
    init(directory: URL) {
        self.directory = directory
    }

    /// Remove the staging directory.
    func removeDirectory() {
        try? FileManager.default.removeItem(at: directory)
    }

    /// Remove the staging directories left behind by previous runs of the app.
    ///
    /// There can be a lot to remove, so this is done away from the main actor.
    @concurrent
    func removeStaleDirectories() async {
        let directories = try? FileManager.default.contentsOfDirectory(at: Self.root, includingPropertiesForKeys: nil)
        for staleDirectory in directories ?? [] where staleDirectory.lastPathComponent != directory.lastPathComponent {
            try? FileManager.default.removeItem(at: staleDirectory)
        }
    }

    /// Stage a file with the given contents.
    /// - Parameters:
    ///   - contents: Contents of the file.
    ///   - filename: Filename for the asset.
    /// - Returns: Asset for the staged file.
    /// - Throws: An error if the file can't be written.
    func stage(_ contents: Data, filename: String) throws -> Asset {
        let stagedURL = try stagedURL(for: filename)
        try contents.write(to: stagedURL)

        return Asset(filename: filename, source: stagedURL)
    }

    /// Stage a copy of a file.
    /// - Parameters:
    ///   - url: URL of the file to copy.
    ///   - filename: Filename for the asset, or `nil` to use the name of the file.
    /// - Returns: Asset for the staged copy.
    /// - Throws: An error if the file can't be copied.
    ///
    /// A file that has been staged before isn't copied again, the asset uses the copy already made. A new copy is a
    /// clone where the file system supports it.
    func stage(copyOf url: URL, filename: String? = nil) throws -> Asset {
        let filename = filename ?? url.lastPathComponent
        let identifier = FileIdentifier(url: url)

        let stagedURL = try stagedURLs.withLock { stagedURLs in
            if let identifier,
               let stagedURL = stagedURLs[identifier],
               FileManager.default.fileExists(atPath: stagedURL.filePath)
            {
                return stagedURL
            }

            let stagedURL = try self.stagedURL(for: filename)
            try FileManager.default.copyItem(at: url, to: stagedURL)
            if let identifier {
                stagedURLs[identifier] = stagedURL
            }
            return stagedURL
        }

        return Asset(filename: filename, source: stagedURL)
    }

    /// Returns the URL to stage a file at.
    /// - Parameter filename: Name of the file.
    /// - Returns: URL in a new, empty directory of its own.
    /// - Throws: An error if the directory can't be created.
    ///
    /// Each file is staged in a directory of its own, so that files keep their names without replacing each other.
    private func stagedURL(for filename: String) throws -> URL {
        let fileDirectory = directory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: fileDirectory, withIntermediateDirectories: true)

        return fileDirectory.appending(path: filename, directoryHint: .notDirectory)
    }
}

extension AssetStaging {
    /// Identity of a file on disk, which is different once the file has been replaced or modified.
    private struct FileIdentifier: Hashable {
        /// Number of the file within its volume.
        let fileNumber: Int

        /// Date the contents of the file were last modified.
        let modificationDate: Date

        /// Number of the volume holding the file.
        let volumeNumber: Int

        /// Create the identifier of a file.
        /// - Parameter url: URL of the file.
        ///
        /// Fails if the attributes of the file can't be read.
        init?(url: URL) {
            guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.filePath),
                  let fileNumber = attributes[.systemFileNumber] as? Int,
                  let modificationDate = attributes[.modificationDate] as? Date,
                  let volumeNumber = attributes[.systemNumber] as? Int
            else {
                return nil
            }

            self.fileNumber = fileNumber
            self.modificationDate = modificationDate
            self.volumeNumber = volumeNumber
        }
    }
}
