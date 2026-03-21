//
//  Resources.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/21/26.
//

import Foundation

private class BundleLocator: NSObject {}

enum Resource {
    private static let bundle = Bundle(for: BundleLocator.self)

    static let mapWinterCampDay23x16 = bundle.url(forResource: "map-winter-camp-day-23x16", withExtension: "jpg")!
    static let tokenGoblin1024 = bundle.url(forResource: "token-goblin-1024", withExtension: "webp")!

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
