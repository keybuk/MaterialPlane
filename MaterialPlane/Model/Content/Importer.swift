//
//  Importer.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/28/26.
//

import FifthEdition
import Foundation
import SwiftData

/// Imports sources of a catalog into the store of imported content.
///
/// An importer is made for one catalog. Each ``Manifest`` it runs is one batch: every source of the batch is staged
/// with its content, and the batch is committed in one save once all of it has loaded. If anything fails, or the
/// task is cancelled, what was staged is discarded, and whatever was imported before is left as it was.
///
/// The importer doesn't ask for access to the folder of an origin: whoever runs it holds that, with
/// ``Origin/accessing(_:)``, for as long as it runs.
actor Importer {
    /// Number of steps in a batch: staging its sources, each kind of content, and the commit.
    private static let stepCount = 27

    /// Catalog whose sources are imported.
    private let catalog: Catalog

    /// Writer of the store.
    private let librarian: Librarian

    /// Loader of the content of the catalog's origin.
    private let loader: ContentLoader

    /// Create an importer.
    /// - Parameters:
    ///   - catalog: Catalog whose sources are imported.
    ///   - librarian: Writer of the store to import into.
    ///   - cache: Cache that files on the web are fetched through.
    init(catalog: Catalog, librarian: Librarian, cache: Cache = .shared) {
        self.catalog = catalog
        self.librarian = librarian
        loader = ContentLoader(origin: catalog.origin, cache: cache)
    }

    /// Import the sources of a manifest, those it chose and all that they require, as one batch.
    /// - Parameters:
    ///   - manifest: Sources to import, with the requirements of each.
    ///   - progress: Progress of the batch, in steps.
    /// - Throws: ``ImporterError`` when the catalog doesn't list a source, ``ContentLoaderError`` for the first file
    ///   that can't be fetched, read or decoded, `CancellationError` when the task is cancelled, or an error when the
    ///   store can't be saved. Nothing is imported then.
    func run(_ manifest: Manifest, progress: consuming Subprogress) async throws {
        let manager = progress.start(totalCount: Self.stepCount)
        var sourceIDs: [String: PersistentIdentifier] = [:]
        do {
            // Stage every source before its content, so that a source the catalog lacks is found before any file is
            // fetched.
            let originID = try await librarian.index(of: catalog.origin)
            let requiredSources = manifest.requiredSources
            for identifier in manifest.allSources.sorted() {
                guard let source = catalog.sources.first(where: { $0.identifier == identifier }) else {
                    throw ImporterError.unlisted(identifier)
                }

                sourceIDs[identifier] = try await librarian.stage(
                    source,
                    version: catalog.version,
                    isRequired: requiredSources.contains(identifier),
                    requirements: manifest.requirements[identifier, default: []].sorted(),
                    from: originID,
                )
            }
            manager.complete(count: 1)

            let entities = try await stageContents(for: sourceIDs, manager: manager)

            // What the catalog counted for a source and wasn't loaded is of a kind that can't be imported yet.
            for (identifier, sourceID) in sourceIDs {
                let counts = catalog.sources.first { $0.identifier == identifier }?.counts ?? [:]
                let skipped = Set(counts.keys).subtracting(entities)
                if !skipped.isEmpty {
                    try await librarian.skip(skipped, for: sourceID)
                }
            }

            try Task.checkCancellation()
            try await librarian.commit(Array(sourceIDs.values))
            manager.complete(count: 1)
        } catch {
            // The error that ended the batch is the one worth reporting, not one from clearing up after it.
            try? await librarian.discard(Array(sourceIDs.values))
            throw error
        }
    }

    /// Load one kind of content of the staged sources, and stage it.
    /// - Parameters:
    ///   - file: Kind of content, and the files that hold it.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Kind of content that was loaded.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, `CancellationError`
    ///   when the task is cancelled, or an error when the content can't be staged.
    private func stage<File, Content: Encodable>(
        _ file: ContentFile<File, Content>,
        for sourceIDs: [String: PersistentIdentifier],
        progress: consuming Subprogress,
    ) async throws -> Entity {
        try Task.checkCancellation()

        // The container says what kind it holds where that is more specific than the kind of the type.
        let entity = File.collections.first { $0.keyPath == file.contents }?.entity ?? Content.entity
        let contents = try await loader.load(file, sources: Set(sourceIDs.keys), progress: progress)
        return try await stage(contents, entity: entity, for: sourceIDs)
    }

    /// Load one kind of content of the staged sources that may be copies of other content, and stage it.
    ///
    /// A copy holds everything it took from its parent once it is resolved, so a source whose file was only read
    /// for the parents in it is not imported.
    /// - Parameters:
    ///   - file: Kind of content, and the files that hold it.
    ///   - configuration: Configuration to start from, which holds the templates that copies may apply.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Kind of content that was loaded.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, `CancellationError`
    ///   when the task is cancelled, or an error when the content can't be staged.
    private func stage<File, Content: Encodable>(
        _ file: CopyingContentFile<File, Content>,
        configuration: File.DecodingConfiguration = File.emptyConfiguration,
        for sourceIDs: [String: PersistentIdentifier],
        progress: consuming Subprogress,
    ) async throws -> Entity {
        try Task.checkCancellation()

        // The container says what kind it holds where that is more specific than the kind of the type.
        let entity = File.collections.first { $0.keyPath == file.contents }?.entity ?? Content.entity
        let contents = try await loader.load(
            file,
            sources: Set(sourceIDs.keys),
            configuration: configuration,
            parents: { _ in nil },
            progress: progress,
        )
        return try await stage(contents, entity: entity, for: sourceIDs)
    }

    /// Stage content of one kind with the sources it comes from.
    /// - Parameters:
    ///   - contents: Content by source identifier. Content of a source that isn't staged is left out.
    ///   - entity: Kind of content it is.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    /// - Returns: Kind of content that was staged.
    /// - Throws: An error when the content can't be staged.
    private func stage(
        _ contents: [String: [some PublishedContent & Encodable & Sendable]],
        entity: Entity,
        for sourceIDs: [String: PersistentIdentifier],
    ) async throws -> Entity {
        for (identifier, contents) in contents {
            if let sourceID = sourceIDs[identifier] {
                try await librarian.stage(contents, entity: entity, for: sourceID)
            }
        }
        return entity
    }

    /// Load every kind of content of the staged sources, and stage it.
    /// - Parameters:
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - manager: Progress of the batch, which each kind completes one step of.
    /// - Returns: Kinds of content that were loaded.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, `CancellationError`
    ///   when the task is cancelled, or an error when the content can't be staged.
    private func stageContents(
        for sourceIDs: [String: PersistentIdentifier],
        manager: ProgressManager,
    ) async throws -> Set<Entity> {
        // A creature may apply the template of any source the catalog offers, so the templates of all of them are
        // loaded.
        let templates = try await loader.load(
            .creatureTemplates,
            sources: Set(catalog.sources.map(\.identifier)),
            progress: manager.subprogress(assigningCount: 1),
        )
        let configuration = CopyDecodingConfiguration<Creature>(
            templates: Dictionary(templates.values.joined().map { ($0.uid, $0) }) { first, _ in first },
        )

        return try await [
            stage(templates, entity: CreatureTemplate.entity, for: sourceIDs),
            stage(
                .creatures,
                configuration: configuration,
                for: sourceIDs,
                progress: manager.subprogress(assigningCount: 1),
            ),
            stage(.actions, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.backgrounds, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.characterOptions, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.conditions, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.diseases, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.feats, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.hazards, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.itemGroups, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.items, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.languages, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.legendaryGroups, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.magicVariants, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.objects, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.optionalFeatures, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.rules, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.senses, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.skills, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.species, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.spells, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.statuses, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.subspecies, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.tables, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            stage(.traps, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
        ]
    }
}
