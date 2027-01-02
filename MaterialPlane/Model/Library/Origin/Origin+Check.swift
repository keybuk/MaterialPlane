//
//  Origin+Check.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import Foundation

extension Origin {
    /// Checks the origin for a newer version of its content, reading no more of it than its changelog.
    ///
    /// A site or a folder changes where it is, so it is read for the version it holds now. A repository read at a
    /// release never changes, so its releases are listed, and the latest is read for the version it holds. Homebrew
    /// has no changelog, and isn't checked.
    ///
    /// Whoever checks a folder holds the access the user gave to it, with ``accessing(isolation:_:)``.
    /// - Parameters:
    ///   - cache: Cache that files on the web are fetched through.
    ///   - urlSession: `URLSession` to list the releases of a repository with.
    /// - Returns: The same place at the version it now holds, such as the same repository at a later release, or
    ///   `nil` when that is the version the origin is already at.
    /// - Throws: ``ContentLoaderError`` if the changelog can't be fetched, read or decoded, or an error when the
    ///   releases of a repository can't be listed.
    func check(cache: Cache = .shared, urlSession: URLSession = .shared) async throws -> Origin? {
        // TODO: Check a Homebrew repository for the commit that its branch is at.
        switch self {
        case .homebrewFile, .homebrewRepository:
            return nil
        case .folder, .repository, .site:
            break
        }

        let origin = try await updated(urlSession: urlSession) ?? self
        let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
        let version = try await ContentLoader(origin: origin, cache: cache).version(progress: progress)
        let checked = origin.with(version: version)
        return if checked == self { nil } else { checked }
    }
}
