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

    static var mapForestCottage32x18: URL {
        get throws {
            try #require(bundle.url(forResource: "map-forest-cottage-32x18", withExtension: "mp4"))
        }
    }

    static var mapWinterCampDay23x16: URL {
        get throws {
            try #require(bundle.url(forResource: "map-winter-camp-day-23x16", withExtension: "jpg"))
        }
    }

    static var tokenGoblin1024: URL {
        get throws {
            try #require(bundle.url(forResource: "token-goblin-1024", withExtension: "webp"))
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
