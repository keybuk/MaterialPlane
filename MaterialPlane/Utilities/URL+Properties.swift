//
//  URL+Properties.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import Foundation
import UniformTypeIdentifiers

extension URL {
    /// Content type of the path at the URL.
    var contentType: UTType? {
        (try? resourceValues(forKeys: [.contentTypeKey]).contentType)
            ?? UTType(filenameExtension: pathExtension)
    }

    /// Returns the standardized file path of the url.
    var filePath: String {
        standardizedFileURL.path(percentEncoded: false)
    }

    /// Returns the filename of the url.
    var fileName: String {
        standardizedFileURL.deletingPathExtension().lastPathComponent
    }

    /// Returns whether a file URL is within a parent directory.
    /// - Parameter parent: Parent URL to test.
    /// - Returns: `true` if this URL is within `parent`.
    func isDescendant(of parent: URL) -> Bool {
        filePath.hasPrefix(parent.filePath)
    }
}
