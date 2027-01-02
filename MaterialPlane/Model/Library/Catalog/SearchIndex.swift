//
//  SearchIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition

/// Index that a 5etools site searches, listing everything the site holds.
///
/// The index is the only file of a site that says what each source holds without reading all of its data files, so
/// it is where the ``counts`` shown for a source come from. 5etools generates it when the site is built, and it has no
/// schema.
struct SearchIndex: Equatable, Hashable, Sendable {
    /// Relative path of the index within a 5etools site.
    static let jsonPath = "search/index.json"

    /// Everything the site holds, in the order of the index.
    var records: [Record]
}

extension SearchIndex {
    /// One thing a 5etools site holds, such as a creature, a spell, or one of its own pages.
    struct Record: Equatable, Hashable, Sendable {
        /// Kind of content, or `nil` when the record isn't content that a source holds, such as a page of the site.
        var entity: Entity?

        /// Name of the record.
        var name: String

        /// Page of the source that the record is on, where known.
        var page: Int?

        /// Identifier of the source the record comes from, or `nil` when it comes from none.
        var source: String?
    }
}

extension SearchIndex {
    /// Number of records of each kind of content, by source.
    ///
    /// These are the numbers the site's own search would find, which can list one piece of content more than once,
    /// so they describe a source and are not an exact count of what an import adds.
    var counts: [String: [Entity: Int]] {
        records.reduce(into: [:]) { counts, record in
            if let entity = record.entity, let source = record.source {
                counts[source, default: [:]][entity, default: 0] += 1
            }
        }
    }
}
