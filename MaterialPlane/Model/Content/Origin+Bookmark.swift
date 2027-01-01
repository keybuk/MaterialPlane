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
        case let .folder(url, _):
            url
        case let .homebrewFile(url) where url.isFileURL:
            url
        case .homebrewFile, .homebrewRepository, .repository, .site:
            nil
        }
    }

    /// Calls the given closure while the app has the access the user gave it to the folder or file of the origin.
    /// - Parameters:
    ///   - isolation: Actor that the closure runs on, which is that of the caller.
    ///   - operation: Closure that reads the files of the origin.
    /// - Returns: The value `operation` returns.
    /// - Throws: The error `operation` throws.
    ///
    /// The app is sandboxed, so a folder or file found again from a bookmark can only be read inside this call. An
    /// origin that reads from the web needs no access, and `operation` is simply called.
    func accessing<Value>(
        isolation _: isolated (any Actor)? = #isolation,
        _ operation: () async throws -> Value,
    ) async rethrows -> Value {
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
        guard let localURL else { return nil }

        // Making the bookmark needs the access it is to carry, which the caller may not be holding.
        let isAccessing = localURL.startAccessingSecurityScopedResource()
        defer {
            if isAccessing {
                localURL.stopAccessingSecurityScopedResource()
            }
        }

        return try localURL.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess])
    }

    /// Returns the origin as a bookmark finds it, with that bookmark.
    ///
    /// A bookmark may spell the location of a folder or file differently from the URL it was made from. An origin
    /// that is kept with its bookmark is kept as this returns it, so that it equals what the bookmark later finds.
    /// - Returns: Origin reading the folder or file as its bookmark finds it, and the bookmark. An origin that reads
    ///   from the web is returned as it is, with no bookmark.
    /// - Throws: An error if the bookmark can't be made, or the folder or file can't be found from it.
    func bookmarked() throws -> (origin: Origin, bookmarkData: Data?) {
        if let bookmarkData = try bookmarkData() {
            try (resolving(bookmarkData: bookmarkData).origin, bookmarkData)
        } else {
            (self, nil)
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
        let origin: Origin = if case .folder = self { .folder(url, version: version) } else { .homebrewFile(url) }

        return (origin, isStale)
    }
}
