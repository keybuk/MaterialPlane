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
        guard let sourceURL = sourceRelease.zipAssets.first?.cacheURL else {
            return
        }

        let sourceArchive = try Archive(url: sourceURL, accessMode: .read)
        guard let bestiaryIndexEntry = sourceArchive[Bestiary.indexEntryPath] else {
            throw ImportError.missingZipEntry(Bestiary.indexEntryPath)
        }

        creatureIndexes.removeAll()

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

        var tokens: [String: URL] = Dictionary(
            uniqueKeysWithValues: creatureIndexes.compactMap { creatureIndex in
                if let tokenPath = creatureIndex.creature.tokenPath,
                   let tokenURL = creatureIndex.creature.tokenURL
                {
                    (tokenPath, tokenURL)
                } else {
                    nil
                }
            },
        )

        // TODO: Progress reporting
        print("Extracting tokens")
        let imagesArchive = try Archive(url: imagesZipCacheURL, accessMode: .read)
        for imageEntry in imagesArchive {
            guard imageEntry.path.hasPrefix("img/") else { continue }

            let tokenPath = String(imageEntry.path.trimmingPrefix("img/"))
            guard let tokenURL = tokens[tokenPath] else { continue }

            print("\(imageEntry.path)")

            do {
                try FileManager.default.removeItem(at: tokenURL)
            } catch {
                print("Failed to remove token at \(tokenURL): \(error.localizedDescription)")
            }

            let checksum = try imagesArchive.extract(imageEntry, to: tokenURL)
            guard checksum == imageEntry.checksum else {
                throw Archive.ArchiveError.invalidCRC32
            }
            tokens.removeValue(forKey: tokenPath)
        }

        // TODO: Progress reporting
        print("Checking for missing tokens")
        for tokenPath in tokens.keys {
            print("⭕️ \(tokenPath)")
        }
    }
}
