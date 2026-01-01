//
//  ContentIndex+Cache.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/1/26.
//

import FifthEdition
import Foundation
import ZIPFoundation

extension GitHubAsset {
    var cacheURL: URL {
        URL.cachesDirectory.appending(path: name, directoryHint: .notDirectory)
    }
}

extension ContentIndex {
    var imagesZipCacheURL: URL? {
        if let sourceCacheURL = sourceRelease.zipAsset?.cacheURL {
            let baseName = sourceCacheURL
                .deletingPathExtension()
                .lastPathComponent

            return sourceCacheURL
                .deletingLastPathComponent()
                .appending(path: "\(baseName)-images.zip", directoryHint: .notDirectory)
        } else {
            return nil
        }
    }

    /// Downloads assets into the caches directory.
    func downloadIntoCache() async throws {
        // TODO: Progress reporting
        try await withThrowingTaskGroup(of: Void.self) { group in
            if let asset = sourceRelease.zipAsset {
                group.addTask {
                    print("Downloading \(self.name) \(asset.name)")
                    try await asset.downloadInto(asset.cacheURL)
                }
            }

            for asset in imageRelease.zipPartAssets {
                group.addTask {
                    print("Downloading \(self.name) \(asset.name)")
                    try await asset.downloadInto(asset.cacheURL)
                }
            }

            try await group.waitForAll()

            if let cacheURL = await imageRelease.zipAsset?.cacheURL, let imagesZipCacheURL {
                print("Recombining Images ZIP")
                try? FileManager.default.removeItem(at: imagesZipCacheURL)
                try await Archive.recombine(cacheURL, to: imagesZipCacheURL)
            }
        }
    }

    /// Removes cached downloads for this content index.
    func removeFromCache() throws {
        if let cacheURL = sourceRelease.zipAsset?.cacheURL {
            try? FileManager.default.removeItem(at: cacheURL)
        }

        for imagePartAsset in imageRelease.zipPartAssets {
            try? FileManager.default.removeItem(at: imagePartAsset.cacheURL)
        }

        if let cacheURL = imagesZipCacheURL {
            try? FileManager.default.removeItem(at: cacheURL)
        }
    }
}
