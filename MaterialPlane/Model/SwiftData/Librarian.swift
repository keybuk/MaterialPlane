//
//  Librarian.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData

/// Background model actor that is the only writer of the store of imported content.
///
/// An import stages each of its sources and their content, then commits them all in one save, or discards them. What
/// crosses into and out of the librarian is always a value or an identifier, never a model.
///
/// A model actor works on the thread of whatever created it, so create the librarian from another actor's isolation
/// and never from the main actor.
@ModelActor
final actor Librarian {
    /// Creates a librarian that works away from the main actor.
    /// - Parameter modelContainer: Container of the store.
    /// - Returns: Librarian of the store.
    ///
    /// Views use this, since a librarian they created directly would do its work on the main actor.
    static func detached(modelContainer: ModelContainer) async -> Librarian {
        await Task.detached { Librarian(modelContainer: modelContainer) }.value
    }

    /// Returns the index of an origin, adding the origin to the store if it isn't there.
    ///
    /// The origin of a folder or file on this Mac is kept as its bookmark finds it, with the bookmark, so that the
    /// app can read it again in a later run.
    /// - Parameter origin: Origin whose catalog is being added.
    /// - Returns: Identifier of the index of the origin.
    /// - Throws: An error when the store can't be read or saved, or the folder or file of the origin can't be
    ///   bookmarked.
    func index(of origin: Origin) throws -> PersistentIdentifier {
        let (origin, bookmarkData) = try origin.bookmarked()

        // Origins are few and are kept encoded, so they are compared here and not by the store.
        let originIndexes = try modelContext.fetch(FetchDescriptor<OriginIndex>())
        if let originIndex = try originIndexes.first(where: { try $0.origin.isSamePlace(as: origin) }) {
            return originIndex.persistentModelID
        }

        let originIndex = try OriginIndex(origin)
        originIndex.bookmarkData = bookmarkData
        modelContext.insert(originIndex)
        try modelContext.save()
        return originIndex.persistentModelID
    }

    /// Records what checking an origin for a newer version found.
    ///
    /// A folder or a site has already changed where it is, so its catalog moves to the origin that was found at once.
    /// A repository stays at the release its sources were imported from until the user takes the update, unless
    /// nothing has been imported from it.
    /// - Parameters:
    ///   - update: Origin at the version the check found, or `nil` when it found the origin as it is.
    ///   - originID: Identifier of the index of the origin that was checked.
    ///   - date: Date of the check.
    /// - Throws: An error when the origin isn't in the store, the store can't be saved, the origin can't be decoded,
    ///   or the origin it can be updated to can't be encoded.
    func record(_ update: Origin?, for originID: PersistentIdentifier, at date: Date = .now) throws {
        let originIndex: OriginIndex = try model(originID)

        if let update {
            originIndex.updateData = try JSONEncoder().encode(update)
        } else {
            originIndex.updateData = nil
        }
        originIndex.checkedAt = date
        if try !originIndex.origin.isImmutable || originIndex.sourceIndexes.isEmpty {
            move(originIndex)
        }
        try modelContext.save()
    }

    /// Time between the checks of a repository, whose releases GitHub only lists so many times an hour.
    private static let repositoryCheckInterval: TimeInterval = 60 * 60

    /// Checks the origin of every catalog for a newer version, and records what each check found.
    ///
    /// A catalog that can't be checked keeps what the last check found.
    /// - Parameters:
    ///   - ignoringInterval: Whether a repository is checked even when it was only a short while ago.
    ///   - date: Date of the check.
    ///   - cache: Cache that files on the web are fetched through.
    ///   - urlSession: `URLSession` to list the releases of a repository with.
    /// - Returns: Error of each catalog that couldn't be checked, by the name of the catalog.
    /// - Throws: An error when the store can't be read.
    func checkOrigins(
        ignoringInterval: Bool,
        at date: Date = .now,
        cache: Cache = .shared,
        urlSession: URLSession = .shared,
    ) async throws -> [String: any Error] {
        var errors: [String: any Error] = [:]
        for originIndex in try modelContext.fetch(FetchDescriptor<OriginIndex>()) {
            let name = originIndex.name
            do {
                let origin = try originIndex.accessibleOrigin
                if !ignoringInterval, origin.isImmutable, let checkedAt = originIndex.checkedAt,
                   date.timeIntervalSince(checkedAt) < Self.repositoryCheckInterval
                {
                    continue
                }

                let originID = originIndex.persistentModelID
                let update = try await origin.accessing {
                    try await origin.check(cache: cache, urlSession: urlSession)
                }
                try record(update, for: originID, at: date)
            } catch {
                errors[name] = error
            }
        }

        return errors
    }

    /// Returns the catalogs that have an update of an imported source, as the last check of each catalog found.
    ///
    /// A catalog has an update of a source that was imported from it, or of one imported from another catalog at an
    /// earlier version than it is of. Such a catalog is read, to learn whether it offers the source, and one that
    /// can't be read is left out: the check of it has just said why.
    /// - Parameter cache: Cache that files on the web are fetched through.
    /// - Returns: Names of the catalogs, in order.
    /// - Throws: An error when the store can't be read.
    func catalogsWithUpdates(cache: Cache = .shared) async throws -> [String] {
        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())

        var names: [String] = []
        for originIndex in try modelContext.fetch(FetchDescriptor<OriginIndex>(sortBy: [SortDescriptor(\.name)])) {
            let name = originIndex.name

            // What the store holds says whether the catalog has an update of its own sources, and a catalog that
            // can be updated to a newer version still has sources of its own.
            if originIndex.sourceIndexes.contains(where: { $0.isImported && $0.hasUpdate }) {
                names.append(name)
                continue
            }

            // Only a catalog that is later than a source of another is worth reading.
            let version = originIndex.version
            let olderIdentifiers = Set(
                sourceIndexes
                    .filter { $0.originIndex !== originIndex }
                    .filter { $0.isOlder(than: version) }
                    .map(\.identifier),
            )
            guard !olderIdentifiers.isEmpty, let origin = try? originIndex.accessibleOrigin else { continue }

            let catalog = try? await origin.accessing {
                let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
                return try await ContentLoader(origin: origin, cache: cache).catalog(progress: progress)
            }
            if let catalog, catalog.sources.contains(where: { olderIdentifiers.contains($0.identifier) }) {
                names.append(name)
            }
        }

        return names
    }

    /// Moves the catalog of an origin to the origin it can be updated to, with the sources imported from it.
    ///
    /// The sources keep the version they were imported at, so each has an update in the catalog it moves to.
    /// - Parameter origin: Origin to move, at any version.
    /// - Throws: An error when the store can't be read or saved. An origin that has nothing to be updated to, or is
    ///   no longer in the store, is left as it is.
    func updateOrigin(_ origin: Origin) throws {
        let originIndexes = try modelContext.fetch(FetchDescriptor<OriginIndex>())
        if let originIndex = try originIndexes.first(where: { try $0.origin.isSamePlace(as: origin) }) {
            move(originIndex)
            try modelContext.save()
        }
    }

    /// Stages a source that is being imported.
    /// - Parameters:
    ///   - source: Source to import, as its catalog lists it.
    ///   - version: Version of the catalog, for an origin that has one.
    ///   - isRequired: Whether the source is imported because another requires it.
    ///   - requirements: Identifiers of the sources this one requires.
    ///   - originID: Identifier of the index of the origin it is imported from.
    /// - Returns: Identifier of the staged index of the source.
    /// - Throws: An error when the origin isn't in the store, or the store can't be saved.
    func stage(
        _ source: Source,
        version: String?,
        isRequired: Bool,
        requirements: [String],
        from originID: PersistentIdentifier,
    ) throws -> PersistentIdentifier {
        let originIndex: OriginIndex = try model(originID)

        let sourceIndex = try SourceIndex(source, version: version, isRequired: isRequired, requirements: requirements)
        originIndex.sourceIndexes.append(sourceIndex)
        try modelContext.save()
        return sourceIndex.persistentModelID
    }

    /// Stages content of a source that is being imported.
    /// - Parameters:
    ///   - contents: Content of one kind to import.
    ///   - entity: Kind of content it is.
    ///   - sourceID: Identifier of the staged index of the source it is imported with.
    /// - Throws: ``LibrarianError`` when the source isn't in the store, or `EncodingError` when the content can't be
    ///   encoded.
    func stage(_ contents: [any CodableContent], entity: Entity, for sourceID: PersistentIdentifier) throws {
        let sourceIndex: SourceIndex = try model(sourceID)

        try sourceIndex.entityIndexes.append(contentsOf: contents.map { try EntityIndex($0, entity: entity) })
    }

    /// Stages the maps of a chapter of the book or adventure of a source that is being imported.
    /// - Parameters:
    ///   - images: Images of the maps, from the text of the chapter.
    ///   - chapter: Index of the chapter, in the contents of the book or adventure.
    ///   - corpusIdentifier: Identifier of the book or adventure.
    ///   - sourceID: Identifier of the staged index of the source it is imported with.
    /// - Throws: ``LibrarianError`` when the source isn't in the store, or `EncodingError` when an image can't be
    ///   encoded.
    func stage(
        _ images: [Entry.Image],
        chapter: Int,
        of corpusIdentifier: String,
        for sourceID: PersistentIdentifier,
    ) throws {
        let sourceIndex: SourceIndex = try model(sourceID)

        try sourceIndex.mapIndexes.append(contentsOf: images.map {
            try MapIndex($0, chapter: chapter, corpusIdentifier: corpusIdentifier)
        })
    }

    /// Records the artwork of a staged source, which is kept for as long as a source has it.
    /// - Parameters:
    ///   - paths: Paths of the artwork, from the root of the images of the origin.
    ///   - sourceID: Identifier of the staged index of the source.
    /// - Throws: An error when the source isn't in the store.
    func stage(artworkAt paths: Set<String>, for sourceID: PersistentIdentifier) throws {
        let sourceIndex: SourceIndex = try model(sourceID)

        sourceIndex.artworkPaths.formUnion(paths)
    }

    /// Records the kinds of content of a staged source that couldn't be imported.
    /// - Parameters:
    ///   - entities: Kinds of content the source holds that were left out.
    ///   - sourceID: Identifier of the staged index of the source.
    /// - Throws: An error when the source isn't in the store.
    func skip(_ entities: Set<Entity>, for sourceID: PersistentIdentifier) throws {
        let sourceIndex: SourceIndex = try model(sourceID)

        sourceIndex.skippedEntities.formUnion(entities)
    }

    /// Commits staged sources, which become the imported ones in a single save.
    ///
    /// A source identifier is imported from one origin at a time, so each source replaces any imported before with
    /// its identifier, whichever origin that came from.
    /// A source that was imported for itself stays so, even when it is replaced by one staged as required.
    /// - Parameter sourceIDs: Identifiers of the staged indexes of the sources.
    /// - Throws: An error when a source isn't in the store, or the store can't be saved. Nothing is committed then.
    func commit(_ sourceIDs: [PersistentIdentifier]) throws {
        do {
            for sourceID in sourceIDs {
                let sourceIndex: SourceIndex = try model(sourceID)

                let identifier = sourceIndex.identifier
                for replaced in try modelContext.fetch(SourceIndex.fetchDescriptorForImported(identifier: identifier)) {
                    if !replaced.isRequired {
                        sourceIndex.isRequired = false
                    }
                    modelContext.delete(replaced)
                }
                sourceIndex.isImported = true
            }
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    /// Discards staged sources and their content, leaving what was imported before as it was.
    /// - Parameter sourceIDs: Identifiers of the staged indexes of the sources.
    /// - Throws: An error when the store can't be saved.
    func discard(_ sourceIDs: [PersistentIdentifier]) throws {
        let staged = try modelContext.fetch(SourceIndex.fetchDescriptorForStaged())
        for sourceIndex in staged where sourceIDs.contains(sourceIndex.persistentModelID) {
            modelContext.delete(sourceIndex)
        }
        try modelContext.save()
    }

    /// Removes imported sources and their content, with the artwork that no other source has.
    ///
    /// The sources that require any of those removed are removed with them, and so are the sources that were
    /// imported only because those removed require them; ``sourcesRemoved(with:)`` says which they are. The magic
    /// items that other sources made from the mundane items of those removed go too.
    /// - Parameters:
    ///   - identifiers: Source identifiers.
    ///   - curator: Keeper of the artwork of imported sources.
    /// - Throws: An error when the store can't be read or saved. Nothing is removed then.
    func remove(_ identifiers: Set<String>, artworkIn curator: Curator) async throws {
        let artworkPaths = try delete(identifiers)
        try modelContext.save()

        await curator.remove(at: artworkPaths)
    }

    /// Removes an origin, with the sources imported from it.
    ///
    /// The sources go as ``remove(_:artworkIn:)`` removes them, so those of other origins that require them go too;
    /// ``sourcesRemoved(withOrigin:)`` says which they are.
    /// Sources of the origin that are still staged are removed with it, which fails the batch that staged them.
    /// - Parameters:
    ///   - originID: Identifier of the index of the origin.
    ///   - curator: Keeper of the artwork of imported sources.
    /// - Throws: ``LibrarianError/missing(_:)`` when the origin isn't in the store, or an error when the store can't
    ///   be read or saved. Nothing is removed then.
    func removeOrigin(_ originID: PersistentIdentifier, artworkIn curator: Curator) async throws {
        let originIndex: OriginIndex = try model(originID)

        let identifiers = Set(originIndex.sourceIndexes.filter(\.isImported).map(\.identifier))
        let artworkPaths = try delete(identifiers)
        modelContext.delete(originIndex)
        try modelContext.save()

        await curator.remove(at: artworkPaths)
    }

    /// Returns which of the given sources are imported, and have no update in a catalog.
    ///
    /// A source imported from the origin of the catalog has an update when the catalog is of another version. One
    /// imported from another origin has none there.
    /// - Parameters:
    ///   - identifiers: Source identifiers.
    ///   - version: Version of the catalog, for an origin that has one.
    ///   - originID: Identifier of the index of the origin of the catalog.
    /// - Returns: Identifiers of those that are imported and have no update.
    /// - Throws: An error when the store can't be read.
    func currentSources(
        among identifiers: Set<String>,
        at version: String?,
        from originID: PersistentIdentifier,
    ) throws -> Set<String> {
        try Set(
            modelContext.fetch(SourceIndex.fetchDescriptorForImported())
                .filter { identifiers.contains($0.identifier) }
                .filter { $0.originIndex?.persistentModelID != originID || $0.version == version }
                .map(\.identifier),
        )
    }

    /// Returns the sources that are imported.
    /// - Returns: Identifiers of the imported sources.
    /// - Throws: An error when the store can't be read.
    func importedSources() throws -> Set<String> {
        try Set(modelContext.fetch(SourceIndex.fetchDescriptorForImported()).map(\.identifier))
    }

    /// Returns the imported content of a kind from the given sources, to copy or make other content from.
    /// - Parameters:
    ///   - entity: Kind of content.
    ///   - sources: Identifiers of the sources to read.
    ///   - type: Type of the content.
    /// - Returns: Content of those sources.
    /// - Throws: An error when the store can't be read, or the content can't be decoded.
    func parents(
        of entity: Entity,
        in sources: Set<String>,
        as type: any CodableContent.Type,
    ) throws -> [any CodableContent] {
        try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
            .filter { sources.contains($0.identifier) }
            .flatMap(\.entityIndexes)
            .filter { $0.entity == entity }
            .map { try $0.content(as: type) }
    }

    /// Returns the imported sources that are removed with the given sources.
    ///
    /// A source can't be kept without those it requires, so the sources that require any of those removed go with
    /// them. A source that was imported only because another requires it goes too, once none of the sources that
    /// are left requires it. A core rulebook is always kept.
    /// - Parameter identifiers: Source identifiers.
    /// - Returns: Identifiers of the other imported sources that are removed with them.
    /// - Throws: An error when the store can't be read.
    func sourcesRemoved(with identifiers: Set<String>) throws -> Set<String> {
        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())

        // Each round finds the sources that require those of the round before, until a round finds none.
        var removedSources = identifiers
        var requiredSources = identifiers
        while !requiredSources.isEmpty {
            requiredSources = Set(
                sourceIndexes.filter { !requiredSources.isDisjoint(with: $0.requirements) }.map(\.identifier),
            ).subtracting(removedSources)
            removedSources.formUnion(requiredSources)
        }

        // Each round finds the sources that only those removed so far require, until a round finds none.
        var unrequiredSources: Set<String>
        repeat {
            let removedRequirements = sourceIndexes.filter { removedSources.contains($0.identifier) }
                .reduce(into: Set<String>()) { $0.formUnion($1.requirements) }
            let requirements = sourceIndexes.filter { !removedSources.contains($0.identifier) }
                .reduce(into: Set<String>()) { $0.formUnion($1.requirements) }
            unrequiredSources = Set(
                sourceIndexes
                    .filter { $0.isRequired && (try? $0.source.kind) != .book(.core) }
                    .map(\.identifier),
            ).intersection(removedRequirements).subtracting(requirements).subtracting(removedSources)
            removedSources.formUnion(unrequiredSources)
        } while !unrequiredSources.isEmpty

        return removedSources.subtracting(identifiers)
    }

    /// Returns the imported sources that are removed with an origin.
    /// - Parameter originID: Identifier of the index of the origin.
    /// - Returns: Identifiers of the sources imported from the origin, and of the sources of other origins that are
    ///   removed with them.
    /// - Throws: ``LibrarianError/missing(_:)`` when the origin isn't in the store, or an error when the store can't
    ///   be read.
    func sourcesRemoved(withOrigin originID: PersistentIdentifier) throws -> Set<String> {
        let originIndex: OriginIndex = try model(originID)

        let identifiers = Set(originIndex.sourceIndexes.filter(\.isImported).map(\.identifier))
        return try identifiers.union(sourcesRemoved(with: identifiers))
    }

    /// Returns the imported core rulebooks that nothing is left to use once sources are removed.
    ///
    /// The core rulebooks of an edition are unused when one of the sources removed is of that edition, and of the
    /// sources that are left, none but those rulebooks is of that edition or requires one of them. They are kept
    /// all the same, so a view can suggest removing them too.
    /// - Parameter identifiers: Identifiers of all the sources that are removed.
    /// - Returns: Identifiers of the core rulebooks that are left unused.
    /// - Throws: An error when the store can't be read.
    func unusedCoreRulebooks(without identifiers: Set<String>) throws -> Set<String> {
        let importedIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
        let removedEditions = Set(
            importedIndexes.filter { identifiers.contains($0.identifier) }.compactMap { try? $0.source.edition },
        )
        let sourceIndexes = importedIndexes.filter { !identifiers.contains($0.identifier) }

        return Set(removedEditions.flatMap { edition -> Set<String> in
            let coreRulebooks = Set(
                sourceIndexes
                    .filter { (try? $0.source.kind) == .book(.core) && (try? $0.source.edition) == edition }
                    .map(\.identifier),
            )
            let isUsed = sourceIndexes.filter { !coreRulebooks.contains($0.identifier) }
                .contains { (try? $0.source.edition) == edition || !coreRulebooks.isDisjoint(with: $0.requirements) }
            return isUsed ? [] : coreRulebooks
        })
    }

    /// Returns the sources imported from an origin that require any of the given sources, to read again with them.
    ///
    /// Only the files of the origin they were imported from can make them again, so those of other origins are left
    /// out.
    /// - Parameters:
    ///   - identifiers: Source identifiers.
    ///   - originID: Identifier of the index of the origin.
    /// - Returns: Identifiers of the sources imported from the origin whose requirements name any of them.
    /// - Throws: An error when the store can't be read.
    func dependents(of identifiers: Set<String>, from originID: PersistentIdentifier) throws -> Set<String> {
        try Set(
            modelContext.fetch(SourceIndex.fetchDescriptorForImported())
                .filter { $0.originIndex?.persistentModelID == originID }
                .filter { !identifiers.isDisjoint(with: $0.requirements) }
                .map(\.identifier),
        )
    }

    /// Returns the sources imported from an origin that hold content of a kind.
    /// - Parameters:
    ///   - entity: Kind of content.
    ///   - originID: Identifier of the index of the origin.
    /// - Returns: Identifiers of the sources imported from the origin that hold any.
    /// - Throws: An error when the store can't be read.
    func sources(holding entity: Entity, from originID: PersistentIdentifier) throws -> Set<String> {
        try Set(
            modelContext.fetch(EntityIndex.fetchDescriptor(entity: entity))
                .compactMap(\.sourceIndex)
                .filter { $0.originIndex?.persistentModelID == originID }
                .map(\.identifier),
        )
    }

    /// Returns the sources that imported sources require, as recorded when each was imported.
    /// - Parameter identifiers: Source identifiers.
    /// - Returns: Identifiers of the sources that each of those that are imported requires, by its identifier.
    /// - Throws: An error when the store can't be read.
    func requirements(of identifiers: Set<String>) throws -> [String: Set<String>] {
        try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
            .filter { identifiers.contains($0.identifier) }
            .reduce(into: [:]) { $0[$1.identifier] = Set($1.requirements) }
    }

    /// Deletes imported sources and their content, with the sources that are removed with them, for the caller to
    /// save.
    ///
    /// The magic items that other sources made from their mundane items are deleted with them. Content that other
    /// sources copied from them is deleted too, since the sources that hold it require them.
    /// - Parameter identifiers: Source identifiers.
    /// - Returns: Paths of the artwork of the sources that no other source has, to remove with them.
    /// - Throws: An error when the store can't be read.
    private func delete(_ identifiers: Set<String>) throws -> Set<String> {
        let identifiers = try identifiers.union(sourcesRemoved(with: identifiers))
        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
            .filter { identifiers.contains($0.identifier) }
        let sourceIDs = Set(sourceIndexes.map(\.persistentModelID))

        // Only an item that a magic variant made is removed, not one printed as the magic form of a mundane item.
        let baseItems = Set(
            sourceIndexes.flatMap(\.entityIndexes).filter { $0.entity == .baseItem }
                .map { UID($0.name, source: $0.source) },
        )
        if !baseItems.isEmpty {
            for entityIndex in try modelContext.fetch(EntityIndex.fetchDescriptor(entity: .item)) {
                // An item that can't be read is left for its own source to remove.
                if let item = try? entityIndex.content(as: Item.self),
                   let baseItem = item.classification?.baseItem,
                   item.magicVariant != nil, baseItems.contains(baseItem)
                {
                    modelContext.delete(entityIndex)
                }
            }
        }

        // A source that is staged has the artwork that it records too, once its batch commits.
        let artworkPaths = sourceIndexes.reduce(into: Set<String>()) { $0.formUnion($1.artworkPaths) }
        let otherIndexes = try modelContext.fetch(FetchDescriptor<SourceIndex>())
            .filter { !sourceIDs.contains($0.persistentModelID) }

        for sourceIndex in sourceIndexes {
            modelContext.delete(sourceIndex)
        }
        return otherIndexes.reduce(into: artworkPaths) { $0.subtract($1.artworkPaths) }
    }

    /// Returns the model with an identifier.
    ///
    /// The actor's own subscript goes on returning a model after it has been deleted, and reading that one traps,
    /// so the model is fetched from the store.
    /// - Parameter id: Identifier of the model.
    /// - Returns: Model fetched from the store, of the type the caller asks for.
    /// - Throws: ``LibrarianError/missing(_:)`` when the model has been deleted, or an error when the store can't be
    ///   read.
    private func model<Model: PersistentModel>(_ id: PersistentIdentifier) throws -> Model {
        var descriptor = FetchDescriptor<Model>(predicate: #Predicate { $0.persistentModelID == id })
        descriptor.fetchLimit = 1
        guard let model = try modelContext.fetch(descriptor).first else { throw LibrarianError.missing(id) }
        return model
    }

    /// Moves a catalog to the origin it can be updated to, when it has one.
    ///
    /// That origin is the same place at a newer version, so the catalog keeps its name.
    /// - Parameter originIndex: Index of the origin to move.
    private func move(_ originIndex: OriginIndex) {
        if let updateData = originIndex.updateData {
            originIndex.originData = updateData
            originIndex.updateData = nil
        }
    }
}
