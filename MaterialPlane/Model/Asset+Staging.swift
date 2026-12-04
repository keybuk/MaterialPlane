//
//  Asset+Staging.swift
//  MaterialPlane
//

import Foundation

/// App-wide temporary directory holding the files of assets that aren't in a saved document yet.
///
/// Files are staged when imported from outside the sandbox, pasted, or removed from a document while undo could still
/// bring them back. Saving a document copies the files it uses into its package.
enum AssetStaging {
    /// Directory containing the staging directories of every run of the app.
    private static let root = URL.temporaryDirectory.appending(path: "Staging", directoryHint: .isDirectory)

    /// Staging directory for this run of the app.
    static let directory = root.appending(path: UUID().uuidString, directoryHint: .isDirectory)

    /// Stage a copy of a file.
    /// - Parameters:
    ///   - url: URL of the file to copy.
    ///   - filename: Filename for the asset, or `nil` to use the name of the file.
    /// - Returns: Asset for the staged copy.
    ///
    /// The copy is a clone where the file system supports it.
    static func stage(copyOf url: URL, filename: String? = nil) throws -> Asset {
        let filename = filename ?? url.lastPathComponent
        let stagedURL = try makeStagedURL(for: filename)
        try FileManager.default.copyItem(at: url, to: stagedURL)

        return Asset(filename: filename, source: stagedURL)
    }

    /// Stage a file with the given contents.
    /// - Parameters:
    ///   - contents: Contents of the file.
    ///   - filename: Filename for the asset.
    /// - Returns: Asset for the staged file.
    static func stage(_ contents: Data, filename: String) throws -> Asset {
        let stagedURL = try makeStagedURL(for: filename)
        try contents.write(to: stagedURL)

        return Asset(filename: filename, source: stagedURL)
    }

    /// Returns the URL to stage a file at.
    /// - Parameter filename: Name of the file.
    ///
    /// Each file is staged in a directory of its own, so that files keep their names without replacing each other.
    private static func makeStagedURL(for filename: String) throws -> URL {
        let fileDirectory = directory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: fileDirectory, withIntermediateDirectories: true)

        return fileDirectory.appending(path: filename, directoryHint: .notDirectory)
    }

    /// Remove the staging directory for this run of the app.
    static func removeDirectory() {
        try? FileManager.default.removeItem(at: directory)
    }

    /// Remove staging directories left behind by previous runs of the app.
    ///
    /// There can be a lot to remove, so this is done away from the main actor.
    @concurrent
    static func removeStaleDirectories() async {
        let directories = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        for staleDirectory in directories ?? [] where staleDirectory.lastPathComponent != directory.lastPathComponent {
            try? FileManager.default.removeItem(at: staleDirectory)
        }
    }
}

extension Asset {
    /// Create an asset by staging a copy of a file from outside the sandbox.
    /// - Parameter url: Security scoped URL of the file.
    ///
    /// The security scoped resource is only accessed for long enough to make the copy.
    init(stagingSecurityScopedResource url: URL) throws {
        guard url.startAccessingSecurityScopedResource() else {
            throw URLError(.noPermissionsToReadFile)
        }
        defer { url.stopAccessingSecurityScopedResource() }

        self = try AssetStaging.stage(copyOf: url)
    }
}
