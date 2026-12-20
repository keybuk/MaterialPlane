//
//  URL+Resource.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/21/26.
//

import Foundation
import Testing

/// Class whose bundle is the test bundle, used to find its resources.
private class BundleLocator: NSObject {}

extension URL {
    /// Bundle holding the test resources.
    private static let testBundle = Bundle(for: BundleLocator.self)

    /// Returns the URL of a test resource.
    /// - Parameters:
    ///   - name: Name of the resource file.
    ///   - pathExtension: Extension of the resource file.
    /// - Returns: URL of the resource in the test bundle.
    /// - Throws: An error recorded by `#require` if the resource is missing.
    static func resource(_ name: String, extension pathExtension: String) throws -> URL {
        try #require(testBundle.url(forResource: name, withExtension: pathExtension))
    }

    /// Returns this URL resolved through a security-scoped bookmark, as the app gets from a file importer.
    /// - Returns: URL resolved from the bookmark.
    /// - Throws: An error if the bookmark can't be created or resolved.
    func securityScopedBookmark() throws -> URL {
        let data = try bookmarkData(
            options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
        )

        var isStale = false
        return try URL(resolvingBookmarkData: data,
                       options: .withSecurityScope,
                       bookmarkDataIsStale: &isStale)
    }
}
