//
//  ReleaseImporter.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/8/26.
//

import FifthEdition
import Foundation
import SwiftData
import ZIPFoundation

/// Actor for importing 5etools data into `ContentIndex`.
final actor ReleaseImporter {
    /// Name of the repository of 5etools images.
    static let imagesRepository = "5etools-img"

    /// Owner of the 5etools repositories.
    static let repositoryOwner = "5etools-mirror-3"

    /// Name of the repository of the 5etools source.
    static let sourceRepository = "5etools-src"

    /// `Activities` to report progress to the UI.
    private let activities: Activities

    /// Actor for modifying `ContentIndex`.
    private let contentIndexActor: ContentIndexActor

    /// `URLSession` to use for checks and downloads.
    let urlSession: URLSession

    /// Create an importer.
    /// - Parameters:
    ///   - modelContainer: Model container to import content into.
    ///   - activities: `Activities` to report progress to.
    ///   - urlSession: `URLSession` to use for checks and downloads.
    init(modelContainer: ModelContainer, activities: Activities, urlSession: URLSession = .shared) {
        contentIndexActor = ContentIndexActor(modelContainer: modelContainer)
        self.activities = activities
        self.urlSession = urlSession
    }

    /// Check for a content update.
    /// - Returns: Tuple of the currently imported version, or `nil` if there is no current import, and latest available
    /// version, or `nil` if the current version is the latest.
    func checkForUpdate() async throws -> (String?, String?) {
        // Get the name of the current content.
        try await contentIndexActor.fetchCurrentContent()
        let currentName = await contentIndexActor.name

        // Check for the latest content.
        do {
            if let (sourceRelease, imageRelease) = try await latestReleaseFromGitHub() {
                try await contentIndexActor.fetchContentFor(sourceRelease: sourceRelease,
                                                            imageRelease: imageRelease)
            } else {
                try await contentIndexActor.fetchLatestUnimportedContent()
            }
        } catch _ as URLError {
            // If we can't check the latest release, we'll use the most recent unimported one.
            try await contentIndexActor.fetchLatestUnimportedContent()
        }

        // If there is a latest content version that is not the same as the current content version, and no answer
        // to whether it should be imported has been given, return the version pair to indicate an update.
        if let latestName = await contentIndexActor.name,
           latestName != currentName,
           await contentIndexActor.shouldImport == nil
        {
            return (currentName, latestName)
        } else {
            return (currentName, nil)
        }
    }

    /// Check GitHub for the latest content release.
    /// - Returns: Tuple of the releases for the source and image archives, or `nil` if no release could be found.
    private func latestReleaseFromGitHub() async throws -> (GitHubRelease, GitHubRelease)? {
        // Check for the latest release, and that it has a matching images release.
        if let sourceRelease = try await GitHubRelease.releasesFor(
               owner: ReleaseImporter.repositoryOwner,
               name: ReleaseImporter.sourceRepository,
               urlSession: urlSession,
           ).latest,
           let releaseName = sourceRelease.name,
           let imageRelease = try await GitHubRelease.releasesFor(
               owner: ReleaseImporter.repositoryOwner,
               name: ReleaseImporter.imagesRepository,
               urlSession: urlSession,
           )[name: releaseName]
        {
            (sourceRelease, imageRelease)
        } else {
            nil
        }
    }

    /// Import content from the latest release.
    ///
    /// ``checkForUpdate()`` must be called first, and must return a latest version, before calling this function.
    func importContent() async throws {
        guard let imageRelease = await contentIndexActor.imageRelease,
              let sourceRelease = await contentIndexActor.sourceRelease
        else {
            preconditionFailure("Missing release to import")
        }

        // Start downloading the images into the caches directory, unless this release was imported before in an older
        // format, since its images are already in place.
        let isImportedInOlderFormat = try await contentIndexActor.isImportedInOlderFormat()
        async let downloadedImageFirstPartURL = isImportedInOlderFormat
            ? nil
            : imageRelease.downloadIntoCache(activities: activities, urlSession: urlSession)

        // Download the source archive, and then import its contents into the index.
        guard let sourceURL = try await sourceRelease.downloadIntoCache(activities: activities, urlSession: urlSession)
        else {
            throw ImportError.missingAssets
        }
        let sourceArchive = try Archive(url: sourceURL, accessMode: .read)

        let creatures = try await importCreatures(from: sourceArchive)

        var images = Dictionary(creatures.compactMap {
            if let tokenPath = $0.tokenPath, let tokenURL = $0.tokenURL {
                (tokenPath, tokenURL)
            } else {
                nil
            }
        }) { a, _ in a }

        // When the release was imported before, only the images that have gone missing since are needed.
        if isImportedInOlderFormat {
            images = images.filter { !FileManager.default.fileExists(atPath: $0.value.filePath) }
        }

        // Wait for the images archive to download, recombine it into a single ZIP we can read, then import images.
        if !images.isEmpty {
            let imageFirstPartURL = if isImportedInOlderFormat {
                try await imageRelease.downloadIntoCache(activities: activities, urlSession: urlSession)
            } else {
                try await downloadedImageFirstPartURL
            }
            guard let imageFirstPartURL else {
                throw ImportError.missingAssets
            }
            let imageURL = try await imageRelease.recombineArchive(imageFirstPartURL, activities: activities)
            let imageArchive = try Archive(url: imageURL, accessMode: .read)

            try await importImages(images, from: imageArchive)
        }

        // Mark the import as complete, then cleanup old content.
        try await contentIndexActor.importComplete(imported: true)

        let activity = await activities.append(title: String(localized: "Cleaning up"),
                                               systemImage: "document.on.trash")
        defer { await activities.remove(activity) }

        try await contentIndexActor.removeOldContent(all: true)
        sourceRelease.removeFromCache()
        imageRelease.removeFromCache()
    }

    /// Import creatures from archive.
    /// - Parameter archive: 5etools source archive.
    /// - Returns: List of `Creature` imported.
    private func importCreatures(from archive: Archive) async throws -> [Creature] {
        var activity = await activities.append(title: String(localized: "Importing Monsters"),
                                               systemImage: "figure.martial.arts.circle")
        defer { await activities.remove(activity) }

        guard let bestiaryIndexEntry = archive[Bestiary.jsonIndexPath] else {
            throw ImportError.missingZipEntry(Bestiary.jsonIndexPath)
        }
        let bestiaryIndex = try archive.extract(bestiaryIndexEntry, as: Index.self)

        activity.progress = 0
        activity.total = Double(bestiaryIndex.entries.count)
        await activities.update(activity)

        var creatures: [Creature] = []
        for (_, bestiaryPath) in bestiaryIndex.entries {
            let bestiaryEntryPath = "\(Bestiary.jsonBasePath)/\(bestiaryPath)"
            guard let bestiaryEntry = archive[bestiaryEntryPath] else {
                throw ImportError.missingZipEntry(bestiaryEntryPath)
            }

            // TODO: Don't fail entire import for a single creature, or even whole book.
            let bestiary = try archive.extract(bestiaryEntry, as: Bestiary.self)
            for creature in bestiary.creatures {
                guard await contentIndexActor.importCreature(creature) else {
                    throw ImportError.encodingError
                }
                creatures.append(creature)
            }

            activity.progress? += 1
            await activities.update(activity)
        }

        return creatures
    }

    /// Import images from archive.
    /// - Parameters:
    ///   - images: List of image path in the archive and destination URL.
    ///   - archive: 5etools image archive.
    private func importImages(_ images: [String: URL], from archive: Archive) async throws {
        var activity = await activities.append(title: String(localized: "Extracting Images"),
                                               systemImage: "photo.circle",
                                               total: Double(images.count))
        defer { await activities.remove(activity) }

        for entry in archive {
            guard entry.path.hasPrefix("img/") else { continue }

            let path = String(entry.path.trimmingPrefix("img/"))
            guard let url = images[path] else { continue }

            do {
                try FileManager.default.removeItem(at: url)
            } catch CocoaError.fileNoSuchFile {
                // No such file is what we want, anything else is probably a problem.
            }

            // TODO: Don't fail entire import for a token.
            let checksum = try archive.extract(entry, to: url)
            guard checksum == entry.checksum else {
                throw Archive.ArchiveError.invalidCRC32
            }

            activity.progress? += 1
            await activities.update(activity)
        }
    }

    /// Skip importing the latest release.
    ///
    /// ``checkForUpdate()`` must be called first, and must return a latest version, before calling this function.
    func skipRelease() async throws {
        try await contentIndexActor.importComplete(imported: false)
        try await contentIndexActor.removeOldContent(all: false)
    }
}

extension ReleaseImporter {
    /// Error importing 5etools content.
    enum ImportError: Error {
        /// A release or creature couldn't be encoded.
        case encodingError

        /// A release doesn't have the expected ZIP assets.
        case missingAssets

        /// An expected file is missing from the ZIP archive.
        case missingZipEntry(String)
    }
}
