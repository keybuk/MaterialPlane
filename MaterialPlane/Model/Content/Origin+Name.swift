//
//  Origin+Name.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation

extension Origin {
    /// Ending of the name of a repository of sources, which isn't part of what it is called.
    static let sourceSuffix = "-src"

    /// Name that the catalog of the origin is listed under.
    ///
    /// A folder or file has the name it has on disk, and a site the name of its host. A repository has its own name,
    /// without the ending of a repository of sources, so that `5etools-src` is named `5etools`.
    var name: String {
        switch self {
        case let .folder(url, _), let .homebrewFile(url):
            url.lastPathComponent
        case let .homebrewRepository(repository, _, _), let .repository(repository, _, _, _):
            if repository.name.count > Self.sourceSuffix.count, repository.name.hasSuffix(Self.sourceSuffix) {
                String(repository.name.dropLast(Self.sourceSuffix.count))
            } else {
                repository.name
            }
        case let .site(url, _):
            url.host() ?? url.absoluteString
        }
    }
}
