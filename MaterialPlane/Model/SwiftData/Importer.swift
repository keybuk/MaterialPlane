//
//  Importer.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/8/26.
//

import FifthEdition
import Foundation
import SwiftData
import ZIPFoundation

/// Actor for importing 5etools data into `ContentIndex`.
final actor Importer {
    enum Error: Swift.Error {
        case missingAssets
        case missingZipEntry(String)
        case encodingError
    }

    static let repositoryOwner = "5etools-mirror-3"
    static let sourceRepository = "5etools-src"
    static let imagesRepository = "5etools-img"

    /// Actor for modifying `ContentIndex`.
    private let contentIndexActor: ContentIndexActor

    /// `Activities` to report progress to the UI.
    private let activities: Activities

    /// `URLSession` to use for checks and downloads.
    let urlSession: URLSession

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
    /// - Returns: Tuple of the releases for the source and image achives, or `nil` if no release could be found.
    private func latestReleaseFromGitHub() async throws -> (GitHubRelease, GitHubRelease)? {
        // Check for the latest release, and that it has a matching images release.
        if let sourceRelease = try await GitHubRelease.releasesFor(
            owner: Importer.repositoryOwner,
            name: Importer.sourceRepository,
            urlSession: urlSession,
        ).latest,
            let releaseName = sourceRelease.name,
            let imageRelease = try await GitHubRelease.releasesFor(
                owner: Importer.repositoryOwner,
                name: Importer.imagesRepository,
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

        // Start downloading the images into the caches directory.
        async let imageFirstPartURL = imageRelease.downloadIntoCache(activities: activities, urlSession: urlSession)

        // Download the source archive, and then import its contents into the index.
        guard let sourceURL = try await sourceRelease.downloadIntoCache(activities: activities, urlSession: urlSession)
        else {
            throw Error.missingAssets
        }
        let sourceArchive = try Archive(url: sourceURL, accessMode: .read)

        let books = try await importBooks(from: sourceArchive)
        let creatures = try await importCreatures(from: sourceArchive)

        let images = Dictionary(books.compactMap {
            if let coverPath = $0.coverPath, let coverURL = $0.coverURL {
                (coverPath, coverURL)
            } else {
                nil
            }
        } + creatures.compactMap {
            if let tokenPath = $0.tokenPath, let tokenURL = $0.tokenURL {
                (tokenPath, tokenURL)
            } else {
                nil
            }
        }) { a, _ in a }

        // Wait for the images archive to download, recombine it into a single ZIP we can read, then import images.
        guard let imageFirstPartURL = try await imageFirstPartURL else {
            throw Error.missingAssets
        }
        let imageURL = try await imageRelease.recombineArchive(imageFirstPartURL, activities: activities)
        let imageArchive = try Archive(url: imageURL, accessMode: .read)

        try await importImages(images, from: imageArchive)

        // Mark the import as complete, then cleanup old content.
        try await contentIndexActor.importComplete(imported: true)

        let activity = await activities.append(title: String(localized: "Cleaning up"),
                                               systemImage: "document.on.trash")
        defer { activities.deferredRemove(activity) }

        try await contentIndexActor.removeOldContent(all: true)
        sourceRelease.removeFromCache()
        imageRelease.removeFromCache()
    }

    /// Import books from archive.
    /// - Parameter archive: 5etools source archive.
    /// - Returns: List of `Book` imported.
    func importBooks(from archive: Archive) async throws -> [BookIndex] {
        var task = await activities.append(title: String(localized: "Importing Books"),
                                           systemImage: "books.vertical")
        defer { activities.deferredRemove(activity) }

        guard let booksEntry = archive[Books.entryPath] else {
            throw Error.missingZipEntry(Books.entryPath)
        }
        let books = try archive.extract(booksEntry, as: Books.self)

        guard let adventuresEntry = archive[Adventures.entryPath] else {
            throw Error.missingZipEntry(Adventures.entryPath)
        }
        let adventures = try archive.extract(adventuresEntry, as: Adventures.self)

        activity.progress = 0
        activity.total = Double(books.book.count + adventures.adventure.count)
        await activity.update(task)

        var books: [Book] = []
        for book in books.book + adventures.adventure {
            guard await contentIndexActor.importBook(book) else {
                throw Error.encodingError
            }
            books.append(book)

            activity.progress? += 1
            await activities.update(activity)
        }

        return books
    }

    /// Import creatures from archive.
    /// - Parameter archive: 5etools source archive.
    /// - Returns: List of `Creature` imported.
    private func importCreatures(from archive: Archive) async throws -> [Creature] {
        var activity = await activities.append(title: String(localized: "Importing Monsters"),
                                               systemImage: "figure.martial.arts.circle")
        defer { activities.deferredRemove(activity) }

        guard let bestiaryIndexEntry = archive[Bestiary.indexEntryPath] else {
            throw Error.missingZipEntry(Bestiary.indexEntryPath)
        }
        let bestiaryIndex = try archive.extract(bestiaryIndexEntry, as: IndexFile.self)

        activity.progress = 0
        activity.total = Double(bestiaryIndex.entries.count)
        await activities.update(activity)

        var creatures: [Creature] = []
        for (bestiarySource, bestiaryPath) in bestiaryIndex.entries {
            let bestiaryEntryPath = "\(Bestiary.entryBasePath)/\(bestiaryPath)"
            guard let bestiaryEntry = archive[bestiaryEntryPath] else {
                throw Error.missingZipEntry(Bestiary.indexEntryPath)
            }

            let bookIndex = await contentIndexActor.bookWith(source: bestiarySource)

            task.caption = bookIndex?.name
            await activity.update(task)

            // TODO: Don't fail entire import for a single creature, or even whole book.
            let bestiary = try archive.extract(bestiaryEntry, as: Bestiary.self)
            for creature in bestiary.monster {
                guard await contentIndexActor.importCreature(creature) else {
                    throw Error.encodingError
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
        defer { activities.deferredRemove(activity) }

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
