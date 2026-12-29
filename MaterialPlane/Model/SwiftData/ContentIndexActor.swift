//
//  ContentIndexActor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/13/26.
//

import FifthEdition
import SwiftData
import SwiftUI
import ZIPFoundation

/// Background model actor for ContentIndex.
///
/// `ContentIndexActor` is used by `ReleaseImporter` to perform background model updates on `ContentIndex`.
///
/// It's necessary because `ModelActor` is weird and inherits the thread of the calling actor, while creating its own
/// isolation. So if `ReleaseImporter` were a `ModelActor` then `ReleaseImporter` would run in its own isolation on the
/// thread of `MainActor`, which would block the UI. By having both as actors, `ReleaseImporter` creates both a new
/// isolation and thread, and `ContentIndexActor` runs on that thread, just in its own isolation.
@ModelActor
final actor ContentIndexActor {
    /// The `ContentIndex` fetched for importing.
    var contentIndex: ContentIndex?

    /// The SwiftData identify of ``contentIndex``.
    var persistentModelID: PersistentIdentifier? {
        contentIndex?.persistentModelID
    }

    /// Release name of ``contentIndex``.
    var name: String? {
        contentIndex?.name
    }

    /// Whether ``contentIndex`` should be imported.
    var shouldImport: Bool? {
        contentIndex?.shouldImport
    }

    /// `GitHubRelease` for the ``contentIndex`` source archive.
    var sourceRelease: GitHubRelease? {
        contentIndex?.sourceRelease
    }

    /// `GitHubRelease` for the ``contentIndex`` image archive.
    var imageRelease: GitHubRelease? {
        contentIndex?.imageRelease
    }

    /// Fetch the current imported content into ``contentIndex``.
    ///
    /// ``contentIndex`` will be `nil` if there is no currently imported content.
    func fetchCurrentContent() throws {
        contentIndex = try modelContext.fetch(ContentIndex.fetchDescriptorForCurrent()).first
    }

    /// Fetch the latest unimported content into ``contentIndex``.
    ///
    /// ``contentIndex`` will be `nil` if there is no unimported content.
    func fetchLatestUnimportedContent() throws {
        contentIndex = try modelContext.fetch(ContentIndex.fetchDescriptorForUnimported()).first
    }

    /// Fetch or create the content index for the given release.
    /// - Parameters:
    ///   - sourceRelease: `GitHubRelease` for the source archive.
    ///   - imageRelease: `GitHubRelease` for the image archive.
    ///
    /// Sets ``contentIndex`` to the record for the given release, creating it if necessary.
    func fetchContentFor(sourceRelease: GitHubRelease, imageRelease: GitHubRelease) throws {
        guard let releaseName = sourceRelease.name else { preconditionFailure("Source release has no name") }

        // Check to see if we've already seen this release, if not, create it.
        contentIndex = try modelContext.fetch(ContentIndex.fetchDescriptor(for: releaseName)).first
        if contentIndex == nil {
            contentIndex = ContentIndex(sourceRelease: sourceRelease, imageRelease: imageRelease)
            guard let contentIndex else { return }

            modelContext.insert(contentIndex)
        }

        try modelContext.save()
    }

    /// Whether the release of ``contentIndex`` was imported before in an older format.
    /// - Returns: `true` if the release is being imported again.
    func isImportedInOlderFormat() throws -> Bool {
        guard let contentIndex else { preconditionFailure("ContentIndex missing") }
        return try modelContext.fetchCount(ContentIndex.fetchDescriptorForOlderFormat(of: contentIndex.name)) > 0
    }

    /// Import a creature into the content.
    /// - Parameter creature: Creature to import.
    /// - Returns: `true` if the creature was successfully imported.
    func importCreature(_ creature: Creature) -> Bool {
        guard let contentIndex else { preconditionFailure("ContentIndex missing") }
        guard let creatureIndex = CreatureIndex(creature) else { return false }
        contentIndex.creatureIndexes.append(creatureIndex)
        return true
    }

    /// Mark the content as imported or declined.
    /// - Parameter imported: `true` if the content was imported, `false` if importing the content was declined.
    func importComplete(imported: Bool) throws {
        guard let contentIndex else { preconditionFailure("ContentIndex missing") }
        contentIndex.shouldImport = imported
        contentIndex.isImported = imported
        if imported {
            contentIndex.format = ContentIndex.currentFormat
        }
        try modelContext.save()
    }

    /// Remove old content records.
    /// - Parameter all: `true` if old imported records should be removed, `false` if only unimported records should be
    /// removed.
    func removeOldContent(all: Bool) async throws {
        for oldContentIndex in try modelContext.fetch(all
            ? ContentIndex.fetchDescriptorForAll()
            : ContentIndex.fetchDescriptorForUnimported())
        {
            guard oldContentIndex != contentIndex else { continue }

            oldContentIndex.sourceRelease.removeFromCache()
            oldContentIndex.imageRelease.removeFromCache()

            modelContext.delete(oldContentIndex)
        }

        try modelContext.save()
    }
}
