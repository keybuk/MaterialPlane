//
//  Changelog.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation

/// History of the releases of a 5etools site.
///
/// A site has one version for all of its content, so the ``latest`` release says whether anything on a site reached by
/// URL may have changed since it was last looked at.
struct Changelog: Equatable, Hashable, Sendable {
    /// Relative path of the changelog within a 5etools site.
    static let jsonPath = "data/changelog.json"

    /// Releases of the site, oldest first.
    var releases: [Release]
}

extension Changelog {
    /// One release of a 5etools site.
    struct Release: Equatable, Hashable, Sendable {
        /// Date of the release.
        var date: Date

        /// Title of the release, which only some have.
        var title: String?

        /// Version of the site, such as `"2.42.0"`.
        var version: String
    }
}

extension Changelog {
    /// Most recent release of the site, or `nil` when the changelog is empty.
    var latest: Release? {
        releases.last
    }
}
