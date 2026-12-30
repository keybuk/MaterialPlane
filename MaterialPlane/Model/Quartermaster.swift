//
//  Quartermaster.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation
import System

/// Keeps the files of assets that aren't in a saved document yet, in a temporary directory.
///
/// Files are staged when imported from outside the sandbox, pasted, or removed from a document while undo could still
/// bring them back. Saving a document copies the files it uses into its package.
///
/// The quartermaster keeps a record of the files it has copied, and gives out the copy already made when asked to
/// stage the same file again, so that assets sharing a file go on sharing one once staged.
@MainActor
final class Quartermaster {
    /// Directory containing the stage directories of every run of the app.
    nonisolated static let root = URL.temporaryDirectory.appending(path: "Assets", directoryHint: .isDirectory)

    /// Quartermaster for this run of the app, shared by every document.
    static let shared = Quartermaster(directory: root.appending(path: UUID().uuidString, directoryHint: .isDirectory))

    /// Directory that files are staged in.
    let directory: URL

    /// Staged copies already made, by the file they were copied from.
    private var stagedURLs: [FileIdentifier: URL] = [:]

    /// Create a quartermaster.
    /// - Parameter directory: Directory that files are staged in, which is created when the first file is staged.
    init(directory: URL) {
        self.directory = directory
    }

    /// Remove the stage directory.
    ///
    /// This can be called from anywhere, since the app removes the directory as it terminates.
    nonisolated func removeDirectory() {
        try? FileManager.default.removeItem(at: directory)
    }

    /// Remove the stage directories left behind by previous runs of the app.
    ///
    /// There can be a lot to remove, so this is done away from the main actor.
    @concurrent
    func removeStaleDirectories() async {
        let directories = try? FileManager.default.contentsOfDirectory(at: Self.root, includingPropertiesForKeys: nil)
        for staleDirectory in directories ?? [] where staleDirectory.lastPathComponent != directory.lastPathComponent {
            try? FileManager.default.removeItem(at: staleDirectory)
        }
    }

    /// Stage an asset.
    /// - Parameter asset: Asset to stage, which must refer to its file by URL.
    /// - Returns: Asset for the staged copy, which is `asset` itself when it's already staged without a number.
    /// - Throws: `CocoaError(.fileNoSuchFile)` if `asset` refers to its file by name, or an error if the file can't
    ///   be copied.
    ///
    /// The staged copy has the name of the file without any number that kept it apart from other files, since those
    /// are only given out when a document is saved.
    func stage(_ asset: Asset) throws -> Asset {
        try stage(asset, filename: asset.preferredName)
    }

    /// Stage an asset under a different filename.
    /// - Parameters:
    ///   - asset: Asset to stage, which must refer to its file by URL.
    ///   - filename: Name for the staged copy, used exactly as given.
    /// - Returns: Asset for the staged copy, which is `asset` itself when it's already staged under `filename`.
    /// - Throws: `CocoaError(.fileNoSuchFile)` if `asset` refers to its file by name, or an error if the file can't
    ///   be copied.
    ///
    /// Only saving a document chooses the filename, to number a file whose name is taken by a different one.
    ///
    /// A security scoped resource is only accessed for long enough to make the copy, which is a clone where the file
    /// system supports it. A file that has been staged before under the same filename isn't copied again.
    func stage(_ asset: Asset, filename: String) throws -> Asset {
        guard case let .url(url) = asset else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: asset.name])
        }

        if url.isDescendant(of: directory), url.lastPathComponent == filename {
            return asset
        }

        let isAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if isAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let identifier = FileIdentifier(url: url)
        if let identifier,
           let stagedURL = stagedURLs[identifier],
           stagedURL.lastPathComponent == filename,
           FileManager.default.fileExists(atPath: stagedURL.filePath)
        {
            return .url(stagedURL)
        }

        let stagedURL = try stagedURL(for: filename)
        try FileManager.default.copyItem(at: url, to: stagedURL)
        if let identifier {
            stagedURLs[identifier] = stagedURL
        }

        return .url(stagedURL)
    }

    /// Stage a file with the given contents.
    /// - Parameters:
    ///   - contents: Contents of the file.
    ///   - filename: Name of the file, which is staged without any number that kept it apart from other files.
    /// - Returns: Asset for the staged file.
    /// - Throws: An error if the file can't be written.
    func stage(_ contents: Data, filename: String) throws -> Asset {
        let stagedURL = try stagedURL(for: Asset.filename(filename).preferredName)
        try contents.write(to: stagedURL)

        return .url(stagedURL)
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

extension Quartermaster {
    /// Identity of a file on disk, which is different once the file has been replaced or modified.
    private struct FileIdentifier: Hashable {
        /// Device holding the file.
        let deviceID: DeviceID

        /// Number of the file within its device.
        let inode: Inode

        /// Nanoseconds part of the time the contents of the file were last modified.
        let modificationNanoseconds: Int

        /// Seconds part of the time the contents of the file were last modified.
        let modificationSeconds: Int

        /// Create the identifier of a file.
        /// - Parameter url: URL of the file.
        ///
        /// Fails if the status of the file can't be read.
        init?(url: URL) {
            guard let stat = try? FilePath(url)?.stat() else {
                return nil
            }

            deviceID = stat.deviceID
            inode = stat.inode
            modificationNanoseconds = stat.st_mtim.tv_nsec
            modificationSeconds = stat.st_mtim.tv_sec
        }
    }
}
