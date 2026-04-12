//
//  Resources.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/21/26.
//

import Foundation
import Testing

private class BundleLocator: NSObject {}

enum Resource {
    private static let bundle = Bundle(for: BundleLocator.self)

    static subscript(_ resource: String, extension ext: String) -> URL {
        get throws {
            try #require(bundle.url(forResource: resource, withExtension: ext))
        }
    }

    static func securityScopedBookmark(for url: URL) throws -> URL {
        let bookmarkData = try url.bookmarkData(
            options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
        )

        var isStale = false
        return try URL(resolvingBookmarkData: bookmarkData,
                       options: .withSecurityScope,
                       bookmarkDataIsStale: &isStale)
    }
}
