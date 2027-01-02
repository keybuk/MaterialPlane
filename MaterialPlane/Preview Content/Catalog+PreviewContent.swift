//
//  Catalog+PreviewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import Foundation

extension Catalog {
    /// Catalog of the preview content, read from its indexes as the catalog of any origin is.
    ///
    /// The preview content is the archive of *Lairs & Leases*, a game almost, but not quite, entirely unlike D&D. It
    /// has the core books of both editions, a supplement that copies their creatures, a setting book and an adventure.
    static let preview = Catalog(
        origin: .folder(.previewContent),
        changelog: Changelog(previewContentPath: Changelog.jsonPath),
        books: Books(previewContentPath: "data/books.json"),
        adventures: Adventures(previewContentPath: "data/adventures.json"),
        unlistedSources: UnlistedSources(),
        searchIndex: SearchIndex(previewContentPath: SearchIndex.jsonPath),
    )
}
