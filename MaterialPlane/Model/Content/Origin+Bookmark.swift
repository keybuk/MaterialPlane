//
//  Origin+Bookmark.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation

extension Origin {
    /// URL of the folder or file on this Mac that the origin reads, or `nil` when it reads from the web.
    var localURL: URL? {
        switch self {
        case let .folder(url):
            url
        case let .homebrewFile(url) where url.isFileURL:
            url
        case .homebrewFile, .homebrewRepository, .repository, .site:
            nil
        }
    }

    /// Calls the given closure while the app has the access the user gave it to the folder or file of the origin.
    /// - Parameter operation: Closure that reads the files of the origin.
    /// - Returns: The value `operation` returns.
    /// - Throws: The error `operation` throws.
    ///
    /// The app is sandboxed, so a folder or file found again from a bookmark can only be read inside this call. An
    /// origin that reads from the web needs no access, and `operation` is simply called.
    func accessing<Value>(_ operation: () async throws -> Value) async rethrows -> Value {
        if let localURL, localURL.startAccessingSecurityScopedResource() {
            defer { localURL.stopAccessingSecurityScopedResource() }
            return try await operation()
        } else {
            return try await operation()
        }
    }

    /// Returns a bookmark that finds the folder or file of the origin again in a later run of the app.
    /// - Returns: Bookmark carrying the access the user gave by choosing the folder or file, or `nil` when the origin
    ///   reads from the web.
    /// - Throws: An error if the bookmark can't be made.
    func bookmarkData() throws -> Data? {
        if let localURL {
            try localURL.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess])
        } else {
            nil
        }
    }

    /// Returns the origin with its folder or file found again from a bookmark.
    /// - Parameter bookmarkData: Bookmark made by ``bookmarkData()``.
    /// - Returns: Origin reading the folder or file where it is now, and whether the bookmark is stale and should be
    ///   made again. An origin that reads from the web is returned as it is.
    /// - Throws: An error if the folder or file can't be found.
    func resolving(bookmarkData: Data) throws -> (origin: Origin, isStale: Bool) {
        if localURL == nil {
            return (self, false)
        }

        var isStale = false
        let url = try URL(resolvingBookmarkData: bookmarkData,
                          options: .withSecurityScope,
                          bookmarkDataIsStale: &isStale)
        let origin: Origin = if case .folder = self { .folder(url) } else { .homebrewFile(url) }

        return (origin, isStale)
    }
}
