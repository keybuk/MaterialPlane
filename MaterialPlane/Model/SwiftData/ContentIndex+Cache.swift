//
//  ContentIndex+Cache.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/1/26.
//

import FifthEdition
import Foundation
import SwiftData
import ZIPFoundation

extension GitHubAsset {
    var cacheURL: URL {
        URL.cachesDirectory.appending(path: name, directoryHint: .notDirectory)
    }
}

extension ContentIndex {
    var imagesZipCacheURL: URL? {
        if let sourceCacheURL = sourceRelease.zipAssets.first?.cacheURL {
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
            let name = name
            for asset in sourceRelease.zipAssets {
                group.addTask {
                    print("Downloading \(name) \(asset.name)")
                    let response = try await URLSession.shared.download(from: asset.browserDownloadURL,
                                                                        into: asset.cacheURL,
                                                                        digest: asset.digest)
                    if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                        throw URLError(.badServerResponse)
                    }
                }
            }

            for asset in imageRelease.zipPartAssets {
                group.addTask {
                    print("Downloading \(name) \(asset.name)")
                    let response = try await URLSession.shared.download(from: asset.browserDownloadURL,
                                                                        into: asset.cacheURL,
                                                                        digest: asset.digest)
                    if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                        throw URLError(.badServerResponse)
                    }
                }
            }

            try await group.waitForAll()

            if let cacheURL = imageRelease.zipAssets.first?.cacheURL, let imagesZipCacheURL {
                print("Recombining Images ZIP")
                do {
                    try FileManager.default.removeItem(at: imagesZipCacheURL)
                } catch {
                    print("Failed to remove cached ZIP from \(imagesZipCacheURL): \(error.localizedDescription)")
                }
                try await Archive.recombine(cacheURL, to: imagesZipCacheURL)
            }
        }
    }

    /// Removes cached downloads for this content index.
    func removeFromCache() throws {
        if let cacheURL = sourceRelease.zipAssets.first?.cacheURL {
            do {
                try FileManager.default.removeItem(at: cacheURL)
            } catch {
                print("Failed to remove cached ZIP from \(cacheURL): \(error.localizedDescription)")
            }
        }

        for imagePartAsset in imageRelease.zipPartAssets {
            do {
                try FileManager.default.removeItem(at: imagePartAsset.cacheURL)
            } catch {
                print("Failed to remove cached ZIP from \(imagePartAsset.cacheURL): \(error.localizedDescription)")
            }
        }

        if let cacheURL = imagesZipCacheURL {
            do {
                try FileManager.default.removeItem(at: cacheURL)
            } catch {
                print("Failed to remove cached ZIP from \(cacheURL): \(error.localizedDescription)")
            }
        }
    }
}
