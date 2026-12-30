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
        if let originIndex = try originIndexes.first(where: { try $0.origin == origin }) {
            return originIndex.persistentModelID
        }

        let originIndex = try OriginIndex(origin)
        originIndex.bookmarkData = bookmarkData
        modelContext.insert(originIndex)
        try modelContext.save()
        return originIndex.persistentModelID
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

    /// Removes an imported source and its content.
    ///
    /// The magic items that other sources made from its mundane items are removed with them. Content that other
    /// sources copied from it is kept, since each copy is whole.
    /// - Parameter identifier: Source identifier.
    /// - Returns: Paths of the artwork of the source that no other source has, to remove with it.
    /// - Throws: An error when the store can't be read or saved.
    func remove(_ identifier: String) throws -> Set<String> {
        let sourceIndexes = try modelContext.fetch(SourceIndex.fetchDescriptorForImported(identifier: identifier))
        let artworkPaths = sourceIndexes.reduce(into: Set<String>()) { $0.formUnion($1.artworkPaths) }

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

        for sourceIndex in sourceIndexes {
            modelContext.delete(sourceIndex)
        }
        try modelContext.save()

        // A source that is staged has the artwork that it records too, once its batch commits.
        return try modelContext.fetch(FetchDescriptor<SourceIndex>()).reduce(into: artworkPaths) {
            $0.subtract($1.artworkPaths)
        }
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

    /// Returns the imported sources that require a source, to warn of before it is removed.
    /// - Parameter identifier: Source identifier.
    /// - Returns: Identifiers of the imported sources whose requirements name it, sorted.
    /// - Throws: An error when the store can't be read.
    func dependents(of identifier: String) throws -> [String] {
        try modelContext.fetch(SourceIndex.fetchDescriptorForImported())
            .filter { $0.requirements.contains(identifier) }
            .map(\.identifier)
            .sorted()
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
}
