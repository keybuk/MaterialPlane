//
//  SecurityScopedFileWrapper.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/15/26.
//

import Foundation

/// FileWrapper for a security scoped URL resource.
///
/// Automatically calls `startAccessingSecurityScopedResource()` on `init` and
/// `stopAccessingSecurityScopedResource()` on `deinit`.
class SecurityScopedFileWrapper: FileWrapper {
    /// URL the file wrapper represents.
    let url: URL

    /// Initialize a security scoped file wrapper.
    /// - Parameters:
    ///   - url: URL of the file to be accessed.
    ///   - options: Option flags for reading the file located at url. See `FileWrapper.ReadingOptions` for possible
    /// values.
    /// - Returns: File wrapper for the file at ``url``.
    override init(url: URL, options: FileWrapper.ReadingOptions = []) throws {
        guard url.startAccessingSecurityScopedResource() else {
            throw URLError(.noPermissionsToReadFile)
        }

        self.url = url
        try super.init(url: url, options: options)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        preconditionFailure("init(coder:) has not been implemented")
    }

    override func encode(with _: NSCoder) {
        preconditionFailure("encode(with:) has not been implemented")
    }

    deinit {
        url.stopAccessingSecurityScopedResource()
    }
}
