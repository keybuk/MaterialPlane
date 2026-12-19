//
//  Asset+Staging.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation

extension Asset {
    /// Create an asset by staging a copy of a file from outside the sandbox.
    /// - Parameter url: Security scoped URL of the file.
    /// - Throws: `URLError(.noPermissionsToReadFile)` if the file can't be accessed, or an error if it can't be
    ///   copied.
    ///
    /// The security scoped resource is only accessed for long enough to make the copy.
    init(stagingSecurityScopedResource url: URL) throws {
        guard url.startAccessingSecurityScopedResource() else {
            throw URLError(.noPermissionsToReadFile)
        }
        defer { url.stopAccessingSecurityScopedResource() }

        self = try AssetStaging.shared.stage(copyOf: url)
    }
}
