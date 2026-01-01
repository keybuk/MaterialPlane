//
//  ContentIndex+Import.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/1/26.
//

import FifthEdition
import Foundation
import ZIPFoundation

extension ContentIndex {
    enum ImportError: Error {
        case missingZipEntry(String)
    }

    func importContent() async throws {
        try await downloadIntoCache()
        try importContentFromCache()
        try importTokensFromCache()
        isImported = true

        // TODO: Leaving the cached downloads to make re-importing easier.
        // try removeFromCache()
    }

    func importContentFromCache() throws {
        guard let sourceURL = sourceRelease.zipAsset?.cacheURL else {
            return
        }

        let sourceArchive = try Archive(url: sourceURL, accessMode: .read)
        guard let bestiaryIndexEntry = sourceArchive[Bestiary.indexEntryPath] else {
            throw ImportError.missingZipEntry(Bestiary.indexEntryPath)
        }

        // TODO: Progress reporting
        let bestiaryIndex = try sourceArchive.extract(bestiaryIndexEntry, as: IndexFile.self)
        for (_, bestiaryPath) in bestiaryIndex.entries {
            print("\(bestiaryPath)")
            let bestiaryEntryPath = "\(Bestiary.entryBasePath)/\(bestiaryPath)"
            guard let bestiaryEntry = sourceArchive[bestiaryEntryPath] else {
                throw ImportError.missingZipEntry(Bestiary.indexEntryPath)
            }

            let bestiary = try sourceArchive.extract(bestiaryEntry, as: Bestiary.self)
            for creature in bestiary.monster {
                guard let creatureIndex = CreatureIndex(creature) else {
                    // TODO: Handle this error
                    print("❌ \(creature.name!)")
                    return
                }

                creatureIndexes.append(creatureIndex)
                print("✔️ \(creature.name!)")
            }
        }
    }

    func importTokensFromCache() throws {
        guard let imagesZipCacheURL else {
            return
        }

        let tokenPaths: Set<String> = Set(creatureIndexes.compactMap { creatureIndex in
            creatureIndex.creature.tokenPath
        })

        // TODO: Progress reporting
        print("Extracting tokens")
        let imagesArchive = try Archive(url: imagesZipCacheURL, accessMode: .read)
        for imageEntry in imagesArchive {
            guard imageEntry.path.hasPrefix("img/") else { continue }
        
            let tokenPath = String(imageEntry.path.trimmingPrefix("img/"))
            guard tokenPaths.contains(tokenPath) else {
                continue
            }

            print("\(imageEntry.path)")

            let tokenURL = URL.applicationSupportDirectory.appending(path: tokenPath, directoryHint: .notDirectory)
            try? FileManager.default.removeItem(at: tokenURL)

            let checksum = try imagesArchive.extract(imageEntry, to: tokenURL)
            guard checksum == imageEntry.checksum else {
                throw Archive.ArchiveError.invalidCRC32
            }
        }
    }
}

