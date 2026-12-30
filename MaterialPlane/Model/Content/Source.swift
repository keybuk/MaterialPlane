//
//  Source.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

/// Source of content that a catalog offers, such as a book or an adventure.
///
/// A source is the unit the user adds to the library. It describes the source as its catalog lists it, before any of
/// its content has been read.
struct Source: Codable, Equatable, Hashable, Sendable {
    /// Name of the source.
    var name: String

    /// Source identifier, such as `"XMM"`.
    var identifier: String

    /// Kind of publication, used for grouping.
    var kind: Kind

    /// Date of publication, where known.
    var published: Date?

    /// Edition of the rules the source belongs to, for books and adventures.
    var edition: Edition?

    /// Cover image, for those that have one.
    var cover: MediaHref?

    /// Number of each kind of content the source holds, where its catalog can say without reading it.
    var counts: [Entity: Int] = [:]

    /// Path of the one file that holds the source, for Homebrew.
    var path: String?
}

extension Source {
    /// Kinds of source, used for grouping.
    enum Kind: Codable, Equatable, Hashable, Sendable {
        /// Adventure, in a group of adventures.
        case adventure(Adventure.Group)

        /// Book, in a group of books.
        case book(Book.Group)

        /// Source that is neither listed as a book nor as an adventure.
        case other
    }
}

extension Source {
    /// Initialize from an adventure.
    /// - Parameter adventure: Information about the adventure.
    init(adventure: Adventure) {
        self.init(
            name: adventure.name,
            identifier: adventure.source,
            kind: .adventure(adventure.group),
            published: adventure.published,
            edition: adventure.edition,
            cover: adventure.cover,
        )
    }

    /// Initialize from a book.
    /// - Parameter book: Information about the book.
    init(book: Book) {
        self.init(
            name: book.name,
            identifier: book.source,
            kind: .book(book.group),
            published: book.published,
            edition: book.edition,
            cover: book.cover,
        )
    }

    /// Initialize from a source that has neither a book nor an adventure.
    /// - Parameter unlistedSource: Name and date of the source.
    init(unlistedSource: UnlistedSource) {
        self.init(
            name: unlistedSource.name,
            identifier: unlistedSource.source,
            kind: .other,
            published: unlistedSource.published,
        )
    }
}
