//
//  Importer.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import SwiftData

/// Imports sources of a catalog into the store of imported content.
///
/// An importer is made for one catalog. Each ``Manifest`` it runs is one batch: every source of the batch is staged
/// with its content, and the batch is committed in one save once all of it has loaded. A source that the batch only
/// requires, and is already imported with no update in the catalog, isn't read again: copies are resolved from its
/// content in the store. If anything fails, or the task is cancelled, what was staged is discarded, and whatever was
/// imported before is left as it was.
///
/// The text of a book or an adventure isn't stored: it is read for the maps in it, which are staged with the source.
///
/// The tokens of the creatures, objects and vehicles of a batch and the covers of its sources are fetched for a
/// ``Curator`` to keep. Artwork that can't be fetched doesn't fail the batch, and is tried again the next time its
/// source is imported. ``Librarian`` removes it with the last source that has it.
///
/// Content that copies from another source is stored as it was made, so it is only as new as what it copied. Each
/// source imported from the catalog's origin that requires one of the batch therefore joins the batch, and is read
/// again with it, as is whatever requires that source in turn. Magic items are made from the mundane items of any
/// source, so the sources imported from the origin that hold magic variants join a batch that has mundane items.
///
/// The importer doesn't ask for access to the folder of an origin: whoever runs it holds that, with
/// ``Origin/accessing(isolation:_:)``, for as long as it runs.
actor Importer {
    /// Containers whose content can't be copies of other content.
    private static let containers: [any PublishedContentContainer.Type] = [
        Actions.self,
        ConditionsAndDiseases.self,
        LootTables.self,
        Rules.self,
        Senses.self,
        Skills.self,
        TrapsAndHazards.self,
    ]

    /// Containers whose content may be copies of other content, and applies no templates.
    private static let copyableContainers: [any CopyableContentContainer.Type] = [
        Decks.self,
        Items.self,
        Spells.self,
    ]

    /// Containers of books or adventures, the text of each of which is read for its maps.
    private static let corpusContainers: [any (PublishedCorpusContainer & Decodable).Type] = [
        Adventures.self,
        Books.self,
    ]

    /// Where the files that each source has of its own are found, which say what the source requires. Those of the
    /// lore about creatures and spells say what the lore requires.
    private static let requirementLocations = Bestiary.collections.map(\.location) + Spells.collections.map(\.location)

    /// Number of steps in a batch: each container, and each ``Step`` besides.
    private static let stepCount = containers.count + copyableContainers.count + corpusContainers.count + Step.count

    /// Catalog whose sources are imported.
    let catalog: Catalog

    /// Keeper of the artwork of imported sources.
    private let curator: Curator

    /// Writer of the store.
    private let librarian: Librarian

    /// Loader of the content of the catalog's origin.
    private let loader: ContentLoader

    /// Create an importer.
    /// - Parameters:
    ///   - catalog: Catalog whose sources are imported.
    ///   - librarian: Writer of the store to import into.
    ///   - curator: Keeper of the artwork of imported sources.
    ///   - cache: Cache that files on the web are fetched through.
    init(catalog: Catalog, librarian: Librarian, curator: Curator = Curator(), cache: Cache = .shared) {
        self.catalog = catalog
        self.curator = curator
        self.librarian = librarian
        loader = ContentLoader(origin: catalog.origin, cache: cache)
    }

    /// Returns the sources that a batch would read, for those of a manifest, without importing any.
    ///
    /// The sources beyond those of the manifest are the ones a batch imports again with it. Those it reads only to
    /// make magic items are left out, since nothing else of theirs changes.
    /// - Parameters:
    ///   - manifest: Sources to import, with the requirements of each.
    ///   - progress: Progress of the search, in rounds.
    /// - Returns: Manifest whose sources are those to read, with the requirements of each. The sources it requires
    ///   are those used from the store.
    /// - Throws: ``ContentLoaderError`` when the file of mundane items can't be fetched, read or decoded, or an error
    ///   when the store can't be read.
    func batchManifest(for manifest: Manifest, progress: consuming Subprogress) async throws -> Manifest {
        let originID = try await librarian.index(of: catalog.origin)
        return try await batchManifest(for: manifest, from: originID, progress: progress).batch
    }

    /// Returns the manifest that imports sources, with what each requires read from its files.
    /// - Parameters:
    ///   - sources: Identifiers of the sources chosen to import.
    ///   - progress: Progress of reading the files.
    /// - Returns: Manifest of the sources, with the requirements of each and of all that they require.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded.
    func manifest(for sources: Set<String>, progress: consuming Subprogress) async throws -> Manifest {
        try await Manifest(sources: sources, locations: Self.requirementLocations, loader: loader, progress: progress)
    }

    /// Import the sources of a manifest, those it chose and all that they require, as one batch with the imported
    /// sources that require any of them.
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
            let originID = try await librarian.index(of: catalog.origin)
            let search = try await batchManifest(
                for: manifest,
                from: originID,
                progress: manager.subprogress(assigningCount: 1),
            )
            var batch = search.batch
            batch.sources.formUnion(search.magicItemSources)

            // Stage every source before its content, so that a source the catalog lacks is found before the files
            // of each container are fetched. The sources of an update are staged as required, which leaves each
            // as the source it replaces was.
            for identifier in batch.sources.sorted() {
                guard let source = catalog.sources.first(where: { $0.identifier == identifier }) else {
                    throw ImporterError.unlisted(identifier)
                }

                sourceIDs[identifier] = try await librarian.stage(
                    source,
                    version: catalog.version,
                    isRequired: manifest.isUpdate || !manifest.sources.contains(identifier),
                    requirements: batch.requirements[identifier, default: []].sorted(),
                    from: originID,
                )
            }

            let entities = try await stageContents(
                for: sourceIDs,
                parentSources: batch.requiredSources,
                manager: manager,
            )

            // What the catalog counted for a source and wasn't loaded is of a kind that isn't imported.
            for (identifier, sourceID) in sourceIDs {
                let counts = catalog.sources.first { $0.identifier == identifier }?.counts ?? [:]
                let skipped = Set(counts.keys).subtracting(entities)
                if !skipped.isEmpty {
                    try await librarian.skip(skipped, for: sourceID)
                }
            }

            // Artwork takes its place first: it is kept by path, so the files of a batch whose commit fails are those
            // the sources imported before would have anyway.
            try Task.checkCancellation()
            try await curator.commit()
            try await librarian.commit(Array(sourceIDs.values))
            manager.complete(count: 1)
        } catch {
            // The error that ended the batch is the one worth reporting, not one from clearing up after it.
            await curator.discard()
            try? await librarian.discard(Array(sourceIDs.values))
            throw error
        }
    }

    /// Returns the sources that a batch reads, for those of a manifest.
    ///
    /// A source that was chosen is read. So is one that a source being read requires, unless it is already imported
    /// with no update in the catalog. So is one imported from the origin that requires a source being read, since
    /// its content may have been copied from that source, unless the catalog no longer lists it.
    ///
    /// A source imported from the origin that holds magic variants is read too when a source being read has mundane
    /// items, to make magic items from them. Its own content is the same unless the catalog has an update of it, so
    /// the sources that require it are only read with it then.
    /// - Parameters:
    ///   - manifest: Sources to import, with the requirements of each.
    ///   - originID: Identifier of the index of the origin of the catalog.
    ///   - progress: Progress of the search, in rounds.
    /// - Returns: Manifest whose sources are those to read, with the requirements of each, and the identifiers of
    ///   the sources to read besides only to make magic items. The sources that the manifest requires are those
    ///   used from the store.
    /// - Throws: ``ContentLoaderError`` when the file of mundane items can't be fetched, read or decoded, or an error
    ///   when the store can't be read.
    private func batchManifest(
        for manifest: Manifest,
        from originID: PersistentIdentifier,
        progress: consuming Subprogress,
    ) async throws -> (batch: Manifest, magicItemSources: Set<String>) {
        // The sources are found in rounds, starting with those that were chosen, until a round adds none.
        let manager = progress.start(totalCount: nil)
        var batch = manifest
        var magicItemSources: Set<String> = []
        var pendingSources = manifest.sources
        while !pendingSources.isEmpty {
            var dependents = try await librarian.dependents(of: pendingSources, from: originID)

            // The file of mundane items is kept by the loader, so it is only read once.
            manager.setCounts { _, total in total = (total ?? 0) + 1 }
            let baseItems = try await loader.load(
                BaseItems.self,
                sources: pendingSources,
                editions: catalog.editions,
                progress: manager.subprogress(assigningCount: 1),
            )
            if baseItems.flatMap(\.items).contains(where: { pendingSources.contains($0.source) }) {
                // Only one with an update is read as a source that requires another is, with those that require it.
                let variantSources = try await librarian.sources(holding: .magicVariant, from: originID)
                let currentVariantSources = try await librarian.currentSources(
                    among: variantSources,
                    at: catalog.version,
                    from: originID,
                )
                dependents.formUnion(variantSources.subtracting(currentVariantSources))
                magicItemSources.formUnion(currentVariantSources)
            }

            dependents = dependents.filter { identifier in catalog.sources.contains { $0.identifier == identifier } }
            let importedSources = dependents.union(magicItemSources)
            try await batch.requirements.merge(librarian.requirements(of: importedSources)) { requirements, _ in
                requirements
            }

            let currentSources = try await librarian.currentSources(
                among: batch.requiredSources.subtracting(dependents),
                at: catalog.version,
                from: originID,
            )
            pendingSources = batch.requiredSources.subtracting(currentSources).union(dependents)
                .subtracting(batch.sources)
            batch.sources.formUnion(pendingSources)
        }

        magicItemSources = magicItemSources.subtracting(batch.sources)
            .filter { identifier in catalog.sources.contains { $0.identifier == identifier } }
        return (batch, magicItemSources)
    }

    /// Load the files that a container has for sources, resolving the copies in them.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - configuration: Configuration to start from, which holds the templates that copies may apply.
    ///   - sources: Identifiers of the sources to load.
    ///   - parentSources: Identifiers of the imported sources whose content copies may start from.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Containers decoded from the files.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, including one
    ///   whose parents are in neither the batch nor those sources, `CancellationError` when the task is cancelled, or
    ///   an error when the store can't be read.
    private func loadResolvingCopies<Container: CopyableContentContainer>(
        _ type: Container.Type,
        configuration: Container.DecodingConfiguration,
        sources: Set<String>,
        parentSources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> [Container] {
        try Task.checkCancellation()

        // Parents in sources that were imported before come from the store, rather than their files.
        var configuration = configuration
        if !parentSources.isEmpty {
            for collection in Container.collections {
                let parents = try await librarian.parents(of: collection.entity, in: parentSources, as: collection.type)
                Container.addParents(parents, of: collection.entity, to: &configuration)
            }
        }

        return try await loader.loadResolvingCopies(
            type,
            sources: sources,
            configuration: configuration,
            progress: progress,
        )
    }

    /// Load the files that a container has for the staged sources, and stage their content.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Kinds of content that the container holds.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, `CancellationError`
    ///   when the task is cancelled, or an error when the content can't be staged.
    private func stage(
        _ type: (some PublishedContentContainer).Type,
        for sourceIDs: [String: PersistentIdentifier],
        progress: consuming Subprogress,
    ) async throws -> Set<Entity> {
        try Task.checkCancellation()

        let containers = try await loader.load(
            type,
            sources: Set(sourceIDs.keys),
            editions: catalog.editions,
            progress: progress,
        )
        return try await stage(containers, for: sourceIDs)
    }

    /// Stage the content of containers, each kind with the source it comes from.
    /// - Parameters:
    ///   - containers: Containers decoded from the files of the staged sources. Content of a source that isn't
    ///     staged, which a file for every source holds, is left out.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    /// - Returns: Kinds of content that the containers hold.
    /// - Throws: An error when the content can't be staged.
    private func stage<Container: ContentContainer>(
        _ containers: [Container],
        for sourceIDs: [String: PersistentIdentifier],
    ) async throws -> Set<Entity> {
        for collection in Container.collections {
            let contents = Dictionary(grouping: containers.flatMap(collection.content(of:))) { $0.source }
            for (identifier, contents) in contents {
                if let sourceID = sourceIDs[identifier] {
                    try await librarian.stage(contents, entity: collection.entity, for: sourceID)
                }
            }
        }

        return Set(Container.collections.map(\.entity))
    }

    /// Number of images that are fetched at the same time.
    private static let concurrentFetchCount = 8

    /// Fetch artwork and stage it with the curator.
    ///
    /// Artwork that is already kept is left as it is, so the tokens of a source that is imported again aren't fetched
    /// again. Artwork that can't be fetched or staged is left out, as is all that remains once the task is cancelled.
    /// - Parameters:
    ///   - paths: Paths of the artwork, from the root of the images of the origin.
    ///   - progress: Progress of the fetch, in images.
    private func stageArtwork(at paths: Set<String>, progress: consuming Subprogress) async {
        // A batch may have no artwork, so starting counts as one more.
        let manager = progress.start(totalCount: paths.count + 1)
        manager.complete(count: 1)
        await withTaskGroup(of: Void.self) { group in
            for (index, path) in paths.sorted().enumerated() {
                if index >= Self.concurrentFetchCount {
                    await group.next()
                }

                group.addTask { [curator, loader] in
                    // Taken before it is known to be needed, so that artwork already kept counts as fetched.
                    let subprogress = manager.subprogress(assigningCount: 1)
                    if !Task.isCancelled,
                       await !curator.hasFile(at: path),
                       let fileURL = try? await loader.imageFile(for: .path(path), progress: subprogress)
                    {
                        try? await curator.stage(fileURL, at: path)
                    }
                }
            }
        }
    }

    /// Load every container for the staged sources, and stage its content.
    /// - Parameters:
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - parentSources: Identifiers of the imported sources whose content copies may start from.
    ///   - manager: Progress of the batch, which each container completes one step of.
    /// - Returns: Kinds of content that the containers hold.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, `CancellationError`
    ///   when the task is cancelled, or an error when the content can't be staged.
    private func stageContents(
        for sourceIDs: [String: PersistentIdentifier],
        parentSources: Set<String>,
        manager: ProgressManager,
    ) async throws -> Set<Entity> {
        var entities: Set<Entity> = []
        for container in Self.containers {
            try await entities.formUnion(
                stage(container, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            )
        }
        for container in Self.copyableContainers {
            try await entities.formUnion(stageResolvingCopies(
                container,
                for: sourceIDs,
                parentSources: parentSources,
                progress: manager.subprogress(assigningCount: 1),
            ))
        }

        // Creatures and legendary groups may apply templates, which are in a file of their own.
        let templates = try await loader.load(
            CreatureTemplates.self,
            sources: Set(sourceIDs.keys),
            editions: catalog.editions,
            progress: manager.subprogress(assigningCount: 1),
        )
        try await entities.formUnion(stage(templates, for: sourceIDs))

        // The creatures, objects and vehicles are kept to fetch their tokens.
        let creatureTemplates = templates.flatMap(\.templates).map { ($0.uid, $0) }
        var bestiaryConfiguration = Bestiary.emptyConfiguration(editions: catalog.editions)
        bestiaryConfiguration.creatures.templates = Dictionary(creatureTemplates) { first, _ in first }
        let bestiaries = try await loadResolvingCopies(
            Bestiary.self,
            configuration: bestiaryConfiguration,
            sources: Set(sourceIDs.keys),
            parentSources: parentSources,
            progress: manager.subprogress(assigningCount: 1),
        )
        try await entities.formUnion(stage(bestiaries, for: sourceIDs))

        let objects = try await loader.load(
            Objects.self,
            sources: Set(sourceIDs.keys),
            editions: catalog.editions,
            progress: manager.subprogress(assigningCount: 1),
        )
        try await entities.formUnion(stage(objects, for: sourceIDs))

        let vehicles = try await loader.load(
            Vehicles.self,
            sources: Set(sourceIDs.keys),
            editions: catalog.editions,
            progress: manager.subprogress(assigningCount: 1),
        )
        try await entities.formUnion(stage(vehicles, for: sourceIDs))

        let legendaryGroupTemplates = templates.flatMap(\.legendaryGroupTemplates).map { ($0.uid, $0) }
        try await entities.formUnion(stageResolvingCopies(
            LegendaryGroups.self,
            configuration: CopyDecodingConfiguration(
                templates: Dictionary(legendaryGroupTemplates) { first, _ in first },
                editions: catalog.editions,
            ),
            for: sourceIDs,
            parentSources: parentSources,
            progress: manager.subprogress(assigningCount: 1),
        ))

        // Magic items are made from mundane ones, so the containers of both are kept to make them from.
        let baseItems = try await loader.load(
            BaseItems.self,
            sources: Set(sourceIDs.keys),
            editions: catalog.editions,
            progress: manager.subprogress(assigningCount: 1),
        )
        try await entities.formUnion(stage(baseItems, for: sourceIDs))

        let magicVariants = try await loadResolvingCopies(
            MagicVariants.self,
            configuration: MagicVariants.emptyConfiguration(editions: catalog.editions),
            sources: Set(sourceIDs.keys),
            parentSources: parentSources,
            progress: manager.subprogress(assigningCount: 1),
        )
        try await entities.formUnion(stage(magicVariants, for: sourceIDs))
        try await stageMagicItems(of: magicVariants, from: baseItems, for: sourceIDs)

        for container in Self.corpusContainers {
            try await entities.formUnion(
                stageWithMaps(container, for: sourceIDs, progress: manager.subprogress(assigningCount: 1)),
            )
        }

        // A cover given by its URL has no path to be kept at, which only Homebrew does.
        let coverPaths = catalog.sources.reduce(into: [String: Set<String>]()) { paths, source in
            if case let .path(path) = source.cover {
                paths[source.identifier] = [path]
            }
        }

        // Each source records its artwork, so that it can be removed with the last source that has it.
        let artworkPaths = [
            tokenPaths(of: bestiaries),
            tokenPaths(of: objects),
            tokenPaths(of: vehicles),
            coverPaths,
        ].reduce(into: [String: Set<String>]()) { artworkPaths, paths in
            artworkPaths.merge(paths) { $0.union($1) }
        }
        for (identifier, sourceID) in sourceIDs {
            if let paths = artworkPaths[identifier] {
                try await librarian.stage(artworkAt: paths, for: sourceID)
            }
        }

        let stagedPaths = sourceIDs.keys.reduce(into: Set<String>()) { $0.formUnion(artworkPaths[$1, default: []]) }
        await stageArtwork(at: stagedPaths, progress: manager.subprogress(assigningCount: 1))

        return entities
    }

    /// Stage the magic items that the magic variants of the staged sources make from mundane items.
    ///
    /// The mundane items are those of the staged sources, and of every source imported before. Each magic item is
    /// staged with the source of its variant.
    /// - Parameters:
    ///   - magicVariants: Containers of magic variants decoded from the files of the staged sources.
    ///   - baseItems: Containers of mundane items decoded from the files of the staged sources.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    /// - Throws: An error when the store can't be read, or the items can't be staged.
    private func stageMagicItems(
        of magicVariants: [MagicVariants],
        from baseItems: [BaseItems],
        for sourceIDs: [String: PersistentIdentifier],
    ) async throws {
        // Mundane items of sources that were imported before come from the store, rather than their files.
        let importedSources = try await librarian.importedSources().subtracting(sourceIDs.keys)
        let baseItems = try await baseItems.flatMap(\.items).filter { sourceIDs[$0.source] != nil }
            + librarian.parents(of: .baseItem, in: importedSources, as: Item.self).compactMap { $0 as? Item }

        // The containers hold the variants of every source, and only those of the staged ones are kept.
        let items = magicVariants.flatMap { $0.items(from: baseItems) }
        for (identifier, items) in Dictionary(grouping: items, by: \.source) {
            if let sourceID = sourceIDs[identifier] {
                try await librarian.stage(items, entity: .item, for: sourceID)
            }
        }
    }

    /// Stage the maps in the text of books or adventures, each with the source of its book or adventure.
    ///
    /// A map is an image of the text that says it is one, wherever it is in a chapter.
    /// - Parameters:
    ///   - container: Container of books or adventures, with their text.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    /// - Throws: An error when the maps can't be staged.
    private func stageMaps<Container: PublishedCorpusContainer>(
        of container: Container,
        for sourceIDs: [String: PersistentIdentifier],
    ) async throws {
        let corpora = Container.collections.flatMap { $0.content(of: container) }
            .compactMap { $0 as? Container.Corpus }
        for corpus in corpora {
            if let sourceID = sourceIDs[corpus.source] {
                for (chapter, entry) in corpus.entries.enumerated() {
                    let images = entry.flattened.compactMap { entry -> Entry.Image? in
                        if case let .image(image) = entry, image.imageType != nil { image } else { nil }
                    }
                    if !images.isEmpty {
                        try await librarian.stage(images, chapter: chapter, of: corpus.id, for: sourceID)
                    }
                }
            }
        }
    }

    /// Load the files that a container has for the staged sources, resolving the copies in them, and stage their
    /// content.
    /// - Parameters:
    ///   - type: Type of the container, whose copies apply no templates.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - parentSources: Identifiers of the imported sources whose content copies may start from.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Kinds of content that the container holds.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, including one
    ///   whose parents are in neither the batch nor those sources, `CancellationError` when the task is cancelled, or
    ///   an error when the content can't be staged.
    private func stageResolvingCopies<Container: CopyableContentContainer>(
        _ type: Container.Type,
        for sourceIDs: [String: PersistentIdentifier],
        parentSources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> Set<Entity> {
        try await stageResolvingCopies(
            type,
            configuration: Container.emptyConfiguration(editions: catalog.editions),
            for: sourceIDs,
            parentSources: parentSources,
            progress: progress,
        )
    }

    /// Load the files that a container has for the staged sources, resolving the copies in them, and stage their
    /// content.
    /// - Parameters:
    ///   - type: Type of the container.
    ///   - configuration: Configuration to start from, which holds the templates that copies may apply.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - parentSources: Identifiers of the imported sources whose content copies may start from.
    ///   - progress: Progress of the load, in files.
    /// - Returns: Kinds of content that the container holds.
    /// - Throws: ``ContentLoaderError`` for the first file that can't be fetched, read or decoded, including one
    ///   whose parents are in neither the batch nor those sources, `CancellationError` when the task is cancelled, or
    ///   an error when the content can't be staged.
    private func stageResolvingCopies<Container: CopyableContentContainer>(
        _ type: Container.Type,
        configuration: Container.DecodingConfiguration,
        for sourceIDs: [String: PersistentIdentifier],
        parentSources: Set<String>,
        progress: consuming Subprogress,
    ) async throws -> Set<Entity> {
        let containers = try await loadResolvingCopies(
            type,
            configuration: configuration,
            sources: Set(sourceIDs.keys),
            parentSources: parentSources,
            progress: progress,
        )
        return try await stage(containers, for: sourceIDs)
    }

    /// Load the file that lists books or adventures, stage those of the staged sources, and stage the maps in the
    /// text of each.
    /// - Parameters:
    ///   - type: Type of the container of books or adventures.
    ///   - sourceIDs: Identifiers of the staged indexes of the sources, by source identifier.
    ///   - progress: Progress of the load, of the listing and then of the texts.
    /// - Returns: Kinds of content that the container holds.
    /// - Throws: An error when the listing or a text can't be loaded, or the content or maps can't be staged.
    private func stageWithMaps<Container: PublishedCorpusContainer & Decodable>(
        _ type: Container.Type,
        for sourceIDs: [String: PersistentIdentifier],
        progress: consuming Subprogress,
    ) async throws -> Set<Entity> {
        let manager = progress.start(totalCount: 2)
        let containers = try await loader.load(
            type,
            sources: Set(sourceIDs.keys),
            progress: manager.subprogress(assigningCount: 1),
        )
        let entities = try await stage(containers, for: sourceIDs)

        // The text of each book or adventure is in a file of its own, decoded with the container that lists it.
        let corpora = containers.flatMap { container in
            Container.collections.flatMap { $0.content(of: container) }
                .compactMap { $0 as? Container.Corpus }
                .filter { sourceIDs[$0.source] != nil }
                .map { (container: container, corpus: $0) }
        }

        // A batch may have no book or adventure, so finding which texts to read counts as one more.
        let textManager = manager.subprogress(assigningCount: 1).start(totalCount: corpora.count + 1)
        textManager.complete(count: 1)
        for (container, corpus) in corpora {
            try Task.checkCancellation()

            let text = try await loader.load(
                type,
                at: Container.entriesPath(for: corpus),
                configuration: container,
                progress: textManager.subprogress(assigningCount: 1),
            )
            try await stageMaps(of: text, for: sourceIDs)
        }

        return entities
    }

    /// Returns the paths of the tokens of the content of containers.
    /// - Parameter containers: Containers decoded from the files of the staged sources.
    /// - Returns: Paths of the tokens of the content that has one, from the root of the images of the origin, by the
    ///   identifier of the source of the content.
    private func tokenPaths<Container: ContentContainer>(of containers: [Container]) -> [String: Set<String>] {
        Container.collections
            .flatMap { collection in containers.flatMap(collection.content(of:)) }
            .reduce(into: [:]) { paths, content in
                if let path = (content as? any TokenProviding)?.tokenPath {
                    paths[content.source, default: []].insert(path)
                }
            }
    }
}

extension Importer {
    /// Steps of a batch besides those of the lists of containers, in the order they are taken.
    private enum Step: CaseIterable {
        /// Finding the sources of the batch.
        case sources

        /// Loading the templates that creatures and legendary groups apply.
        case templates

        /// Staging the creatures.
        case bestiary

        /// Staging the objects.
        case objects

        /// Staging the vehicles.
        case vehicles

        /// Staging the legendary groups.
        case legendaryGroups

        /// Staging the mundane items.
        case baseItems

        /// Staging the magic variants, and the magic items made from the mundane items.
        case magicVariants

        /// Fetching the tokens of creatures, objects and vehicles, and the covers of sources.
        case artwork

        /// Committing the batch.
        case commit

        /// Number of steps.
        static let count = allCases.count
    }
}
