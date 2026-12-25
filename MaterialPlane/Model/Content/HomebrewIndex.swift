//
//  HomebrewIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

/// Index of the files of a Homebrew repository.
///
/// A Homebrew repository has no list of books. Its `_generated` directory instead holds five small indexes of its
/// files, each keyed a different way, which together say what every file is without reading it. This brings them
/// together by file.
struct HomebrewIndex: Equatable, Hashable, Sendable {
    /// Relative path of the index of adventures and books within a Homebrew repository.
    static let adventureBookIDsJSONPath = "_generated/index-adventure-book-ids.json"

    /// Relative path of the index of the names of each file within a Homebrew repository.
    static let metaJSONPath = "_generated/index-meta.json"

    /// Relative path of the index of the kinds of content in each file within a Homebrew repository.
    static let propsJSONPath = "_generated/index-props.json"

    /// Relative path of the index of the file of each source within a Homebrew repository.
    static let sourcesJSONPath = "_generated/index-sources.json"

    /// Relative path of the index of the dates of each file within a Homebrew repository.
    static let timestampsJSONPath = "_generated/index-timestamps.json"

    /// Files of the repository, by their path within it.
    var files: [String: File]

    /// Adventures and books that the files hold.
    var publications: Set<Publication>
}

extension HomebrewIndex {
    /// One file of a Homebrew repository.
    struct File: Equatable, Hashable, Sendable {
        /// Date the file was added to the repository, where known.
        var added: Date?

        /// Kinds of content the file holds.
        var entities: Set<Entity> = []

        /// Date the file was last changed, where known.
        var modified: Date?

        /// Names of the sources the file holds, in the order of the file.
        ///
        /// These can't be matched to ``sources`` when there are several, since those have no order.
        var names: [String] = []

        /// Date of publication, where the file gives one.
        var published: Date?

        /// Identifiers of the sources the file holds.
        var sources: Set<String> = []
    }
}

extension HomebrewIndex {
    /// Adventure or book that a file of a Homebrew repository holds.
    struct Publication: Decodable, Equatable, Hashable, Sendable {
        /// Name of the adventure or book.
        var name: String

        /// Unique identifier used to reference the adventure or book in links.
        var id: String

        /// Source identifier the adventure or book belongs to.
        var source: String
    }
}
