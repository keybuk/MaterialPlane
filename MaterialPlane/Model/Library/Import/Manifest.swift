//
//  Manifest.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation

/// What one batch imports: the sources that were chosen, and the sources those can't do without.
///
/// A source requires another when its files say that its content depends on the other's, as a creature that is a
/// copy depends on the creature it copies. Requirements are followed all the way down, since a required source may
/// require more itself.
struct Manifest: Equatable, Hashable, Sendable {
    /// Identifiers of every source to import: those chosen, and all that they require.
    var allSources: Set<String> {
        var allSources = sources
        var pending = sources
        while let source = pending.popFirst() {
            for requirement in requirements[source, default: []] where allSources.insert(requirement).inserted {
                pending.insert(requirement)
            }
        }
        return allSources
    }

    /// Identifiers of the sources imported only because another requires them.
    var requiredSources: Set<String> {
        allSources.subtracting(sources)
    }

    /// Whether the batch updates its sources rather than imports sources that were chosen.
    ///
    /// The sources of an update were imported before, and each stays chosen, or required, as it was.
    var isUpdate = false

    /// Identifiers of the sources that each source requires, by its identifier.
    ///
    /// A source whose requirements have been read is here even when it requires nothing.
    var requirements: [String: Set<String>] = [:]

    /// Identifiers of the sources chosen to import.
    var sources: Set<String>

    /// Create a manifest of sources whose requirements aren't known yet.
    /// - Parameter sources: Identifiers of the sources chosen to import.
    init(sources: Set<String>) {
        self.sources = sources
    }

    /// Create a manifest by reading the requirements of sources from their files.
    /// - Parameters:
    ///   - sources: Identifiers of the sources chosen to import.
    ///   - locations: Where the files that each source has of its own are found, for each kind of content.
    ///   - loader: Loader of the origin the sources are imported from.
    ///   - progress: Progress of reading the files.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded.
    init(
        sources: Set<String>,
        locations: [ContentLocation],
        loader: ContentLoader,
        progress: consuming Subprogress,
    ) async throws {
        self.init(sources: sources)

        // Read the files of the sources that the last round added, until a round adds none.
        let manager = progress.start(totalCount: nil)
        var pending = sources
        while !pending.isEmpty {
            manager.setCounts { _, total in total = (total ?? 0) + locations.count }
            for location in locations {
                let metadata = try await loader.metadata(
                    at: location,
                    sources: pending,
                    progress: manager.subprogress(assigningCount: 1),
                )
                for (source, meta) in metadata {
                    require(meta, for: source)
                }
            }

            requirements.merge(pending.map { ($0, []) }) { requirements, _ in requirements }
            pending = allSources.subtracting(requirements.keys)
        }
    }

    /// Adds the sources that the metadata of a file says its content depends on to the requirements of a source.
    /// - Parameters:
    ///   - meta: Metadata of a file of the source.
    ///   - source: Identifier of the source.
    mutating func require(_ meta: Meta, for source: String) {
        let dependencies = meta.dependencies.values.reduce(into: Set<String>()) { $0.formUnion($1) }
        requirements[source, default: []].formUnion(dependencies.subtracting([source]))
    }
}
