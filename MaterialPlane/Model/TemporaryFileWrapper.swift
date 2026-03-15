//
//  TemporaryFileWrapper.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/12/26.
//

import Foundation
import UniformTypeIdentifiers

/// FileWrapper for a temporary URL resource.
///
///
/// Temporary file cleaned up after use.
class TemporaryFileWrapper: FileWrapper {
    /// URL the file wrapper represents.
    let url: URL

    /// Initialize a temporary file wrapper instance copying the file from an original URL.
    /// - Parameters:
    ///   - url: URL of the file to be copied.
    ///   - options: Option flags for reading the file located at url. See `FileWrapper.ReadingOptions` for possible
    /// values.
    /// - Returns: File wrapper for a temporary file copy of the file at ``url``.
    ///
    /// The temporary file is removed when this instance is deallocated.
    override init(url: URL, options: FileWrapper.ReadingOptions = []) throws {
        guard let contentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType,
              let preferredFilenameExtension = contentType.preferredFilenameExtension
        else {
            throw URLError(.unsupportedURL)
        }

        self.url = URL.temporaryDirectory.appending(
            path: "\(UUID().uuidString).\(preferredFilenameExtension)",
            directoryHint: .notDirectory,
        )

        try FileManager.default.copyItem(at: url, to: self.url)
        try super.init(url: url, options: options)

        preferredFilename = url.lastPathComponent
    }

    init(regularFileWithContents contents: Data, options: Data.WritingOptions = []) throws {
        url = URL.temporaryDirectory.appending(
            path: UUID().uuidString,
            directoryHint: .notDirectory,
        )

        try contents.write(to: url, options: options)
        try super.init(url: url)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            print("\(preferredFilename!): error removing temporary file: \(error)")
        }
    }
}
