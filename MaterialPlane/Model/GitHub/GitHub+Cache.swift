//
//  GitHub+Cache.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/14/26.
//

import Foundation
import Subprocess

extension GitHubAsset {
    /// URL within the caches directory where this asset will be downloaded to.
    var cacheURL: URL {
        URL.cachesDirectory.appending(path: name, directoryHint: .notDirectory)
    }
}

extension GitHubRelease {
    private static let zipContentType = "application/zip"
    private static let zipPartContentType = "application/octet-stream"

    /// Uploaded ZIP assets for this release.
    var zipAssets: [GitHubAsset] {
        assets.filter { asset in
            asset.contentType == Self.zipContentType && asset.state == .uploaded
        }
    }

    /// Uploaded ZIP and ZIp Part assets for this release.
    var zipPartAssets: [GitHubAsset] {
        assets.filter { asset in
            (asset.contentType == Self.zipContentType || asset.contentType == Self.zipPartContentType) &&
                asset.state == .uploaded
        }
    }

    /// URL within the caches directory where the recombined ZIP for this release will be placed.
    var recombinedURL: URL {
        let baseName = zipAssets.first?.cacheURL
            .deletingPathExtension()
            .lastPathComponent
            ?? "img-\(name ?? tagName)"

        return URL.cachesDirectory
            .appending(path: "\(baseName)-fixed.zip", directoryHint: .notDirectory)
    }

    /// Download assets for this release into the caches directory.
    /// - Parameters:
    ///   - activities: `Activities` to report progress.
    ///   - urlSession: `URLSession` to use for downloading, defaults to `.shared`.
    /// - Returns: URL where the ZIP file for this release can be found or `nil` if none.
    func downloadIntoCache(activities: Activities, urlSession: URLSession = .shared) async throws -> URL? {
        try await withThrowingTaskGroup { group in
            for asset in zipPartAssets {
                group.addTask {
                    var activity = await activities.append(title: String(localized: "Downloading \(asset.name)"),
                                                           systemImage: asset.contentType == GitHubRelease
                                                               .zipContentType
                                                               ? "square.and.arrow.down"
                                                               : "square.and.arrow.down.on.square",
                                                           total: 1.0)
                    defer { activities.deferredRemove(activity) }

                    let response = try await urlSession.download(from: asset.browserDownloadURL,
                                                                 into: asset.cacheURL,
                                                                 digest: asset.digest)
                    { @MainActor bytesWritten, bytesExpected in
                        activity.progress = Double(bytesWritten) / Double(bytesExpected)
                        activity.caption = String(localized: """
                        \(bytesWritten, format: .byteCount(style: .file)) \
                        of \(bytesExpected, format: .byteCount(style: .file))
                        """)
                        activities.update(activity)
                    } validating: { @MainActor in
                        activity.progress = nil
                        activity.caption = String(localized: "Validating archive")
                        activities.update(activity)
                    }
                    if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                        throw URLError(.badServerResponse)
                    }
                }
            }

            try await group.waitForAll()
        }

        return zipAssets.first?.cacheURL
    }

    /// Recombine downloaded multi-part ZIP for this release into a single ZIP file.
    /// - Parameters:
    ///   - firstPartURL: URL of the first part, as returned from `downloadIntoCache(activities:)`.
    ///   - activities: `Activities` to report progress.
    /// - Returns: URL where the recombined ZIP file can be found.
    func recombineArchive(_ firstPartURL: URL, activities: Activities) async throws -> URL {
        guard !FileManager.default.fileExists(atPath: recombinedURL.filePath)
        else { return recombinedURL }

        let activity = await activities
            .append(title: String(localized: "Recombining \(recombinedURL.lastPathComponent)"),
                    systemImage: "square.stack")
        defer { activities.deferredRemove(activity) }

        let outcome = try await run(.name("zip"),
                                    arguments: [
                                        "--fix",
                                        firstPartURL.filePath,
                                        "--out",
                                        recombinedURL.filePath,
                                    ],
                                    output: .discarded,
                                    error: .standardError)

        guard outcome.terminationStatus == .exited(0) else {
            throw CocoaError(.fileWriteUnknown)
        }

        return recombinedURL
    }

    /// Remove downloaded assets for this release from the caches directory.
    func removeFromCache() {
        for cacheURL in zipPartAssets.map(\.cacheURL) + [recombinedURL] {
            do {
                try FileManager.default.removeItem(at: cacheURL)
            } catch CocoaError.fileNoSuchFile {
                // No such file is what we want, anything else is probably a problem.
            } catch {
                print("Failed to remove cached ZIP from \(cacheURL): \(error.localizedDescription)")
            }
        }
    }
}
