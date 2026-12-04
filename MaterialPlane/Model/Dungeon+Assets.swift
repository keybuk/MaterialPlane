//
//  Dungeon+Assets.swift
//  MaterialPlane
//

import Foundation
import SwiftUI

extension Dungeon {
    /// Returns the URL of the file for an asset.
    /// - Parameters:
    ///   - asset: Asset to find.
    ///   - directory: Directory within the document package that holds the asset.
    /// - Returns: URL of the file, or `nil` if it can't be found.
    ///
    /// The asset's own source is preferred, then the file in the saved document, then the package the dungeon was
    /// last read from. Resolve an asset each time its file is needed: the document can be renamed or moved while open.
    ///
    /// An asset that has a source isn't looked for in the document by name, because its filename can be out of date:
    /// saving numbers the files again, and a map or token brought back by undo may have been removed before that.
    func url(for asset: Asset, in directory: Path) -> URL? {
        let fileManager = FileManager.default

        func packagedURL(in packageURL: URL?) -> URL? {
            guard let url = packageURL?
                .appending(path: directory.rawValue, directoryHint: .isDirectory)
                .appending(path: asset.filename, directoryHint: .notDirectory),
                fileManager.fileExists(atPath: url.filePath)
            else { return nil }

            return url
        }

        if let source = asset.source, fileManager.fileExists(atPath: source.filePath) {
            return source
        } else if let url = packagedURL(in: configuration?.fileURL) {
            return url
        } else {
            return packagedURL(in: readSourceURL)
        }
    }

    /// Returns the URL of the image or video file for a map.
    func url(for map: Map) -> URL? {
        map.asset.flatMap { url(for: $0, in: .mapsDir) }
    }

    /// Returns the URL of the image file for a token.
    func url(for token: Token) -> URL? {
        token.asset.flatMap { url(for: $0, in: .tokensDir) }
    }

    /// Returns an asset with a source, so that it no longer depends on its file in the document package.
    /// - Parameters:
    ///   - asset: Asset being removed from the dungeon, or renamed.
    ///   - directory: Directory within the document package that holds the asset.
    ///   - stagedURLs: Staged copies already made, by the URL they were copied from. Pass the same dictionary for
    ///     each of a group of assets, so that those sharing a file go on sharing the staged copy.
    /// - Returns: `asset` with ``Asset/source`` set to a staged copy if it didn't already have a usable one.
    ///
    /// Each save writes a new package containing only the assets in use, under the filenames worked out for that
    /// save. A removed map or token that's held for undo, or an asset that's about to be given a different filename,
    /// has to find its file somewhere else.
    func parked(_ asset: Asset?, in directory: Path, stagedURLs: inout [URL: URL]) -> Asset? {
        guard var asset else { return nil }
        if let source = asset.source, FileManager.default.fileExists(atPath: source.filePath) {
            return asset
        }

        guard let url = url(for: asset, in: directory) else { return asset }
        if let stagedURL = stagedURLs[url] {
            asset.source = stagedURL
            return asset
        }

        do {
            asset.source = try AssetStaging.stage(copyOf: url, filename: asset.filename).source
            stagedURLs[url] = asset.source
        } catch {
            print("Failed to stage \(asset.filename): \(error.localizedDescription)")
        }

        return asset
    }
}
