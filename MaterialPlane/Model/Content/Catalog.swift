//
//  Catalog.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition

/// Sources of content that an origin offers.
///
/// A catalog is what an ``Origin`` is turned into once its indexes have been read: enough to list its sources and say
/// what each holds, without having read any of their content.
struct Catalog: Equatable, Hashable, Sendable {
    /// Edition of the rules that each source is for, which its content takes when it is loaded.
    ///
    /// A source that isn't here, as none of Homebrew is, is for whichever edition its content says.
    var editions: SourceEditions = [:]

    /// Where the sources are read from, with the version of the content that was read.
    var origin: Origin

    /// Sources offered, books first, then adventures, then the rest.
    var sources: [Source]
}

extension Catalog {
    /// Version of all of the content, for an origin that has one.
    var version: String? {
        origin.version
    }
}

extension Catalog {
    /// Initialize from the indexes of 5etools.
    ///
    /// A source that is both a book and an adventure is offered once, as the book. Content also comes from sources
    /// that are neither, which are only found by what the search index lists for them.
    /// - Parameters:
    ///   - origin: Where the indexes were read from.
    ///   - changelog: History of releases, which gives the version of the origin.
    ///   - books: Collection of books.
    ///   - adventures: Collection of adventures.
    ///   - unlistedSources: Names of the sources that have neither a book nor an adventure.
    ///   - searchIndex: Index of everything the origin holds, which gives the counts of each source.
    init(
        origin: Origin,
        changelog: Changelog,
        books: Books,
        adventures: Adventures,
        unlistedSources: UnlistedSources,
        searchIndex: SearchIndex,
    ) {
        let counts = searchIndex.counts

        // Books and adventures are listed whether or not the index knows them.
        let listed = (books.books.map(Source.init(book:)) + adventures.adventures.map(Source.init(adventure:)))
            .reduce(into: [Source]()) { sources, source in
                if !sources.contains(where: { $0.identifier == source.identifier }) {
                    sources.append(source)
                }
            }

        // Any other source is one the index has content for, with a name if it has been given one.
        let unlistedSources = Dictionary(
            unlistedSources.unlistedSource.map { ($0.source, $0) },
            uniquingKeysWith: { first, _ in first },
        )
        let listedIdentifiers = Set(listed.map(\.identifier))
        let others = counts.keys.filter { !listedIdentifiers.contains($0) }.sorted().map { identifier in
            if let unlistedSource = unlistedSources[identifier] {
                Source(unlistedSource: unlistedSource)
            } else {
                Source(name: identifier, identifier: identifier, kind: .other)
            }
        }

        editions = SourceEditions(books: books, adventures: adventures)
        self.origin = origin.with(version: changelog.latest?.version)
        sources = (listed + others).map { source in
            var source = source
            source.counts = counts[source.identifier] ?? [:]
            return source
        }
    }
}
