//
//  Dungeon+Assets.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation
import OrderedCollections
import OSLog
import SwiftUI

extension Dungeon {
    /// Replace the assets that have been written to the document with assets for their files there.
    ///
    /// An asset is only replaced once its file can be found in the document, since the package that was written is
    /// moved into place afterwards.
    func adoptWrittenAssets() {
        for (filename, url) in writtenAssetURLs where resolve(.filename(filename)) != nil {
            for key in maps.keys where maps[key]?.asset == .url(url) {
                maps[key]?.asset = .filename(filename)
            }
            for key in tokens.keys where tokens[key]?.asset == .url(url) {
                tokens[key]?.asset = .filename(filename)
            }

            writtenAssetURLs[filename] = nil
        }
    }

    /// Note that a snapshot of the dungeon has been written, so that its assets refer to the files in the document.
    /// - Parameter assetURLs: URL that the file of each filename was copied from.
    ///
    /// The assets are replaced now if the package is already in place, otherwise when the document's configuration
    /// next changes, or before the next save.
    func didWrite(assetURLs: [String: URL]) {
        writtenAssetURLs = assetURLs
        adoptWrittenAssets()

        if !writtenAssetURLs.isEmpty {
            withObservationTracking {
                _ = configuration?.fileURL
                _ = configuration?.lastContentModificationDate
            } onChange: { [weak self] in
                Task { @MainActor in
                    self?.adoptWrittenAssets()
                }
            }
        }
    }

    /// Name the files of the assets for a save.
    /// - Returns: Filename to save each asset of the dungeon as.
    ///
    /// Assets written by an earlier save refer to their files in the document first. A file in the document keeps
    /// its filename. Any other file keeps its name where no other file has it, and is otherwise staged again under
    /// that name with a number, which replaces its asset in the dungeon. Names that differ only in case are the same
    /// name. Maps and tokens with the same asset share its file.
    func nameAssets() throws -> [Asset: String] {
        adoptWrittenAssets()

        let assets = OrderedSet(maps.values.compactMap(\.asset) + tokens.values.compactMap(\.asset))
        var filenames: [Asset: String] = [:]
        var usedNames: Set<String> = []

        // Files in the document keep their names.
        for asset in assets {
            if case let .filename(filename) = asset {
                filenames[asset] = filename
                usedNames.insert(filename.lowercased())
            }
        }

        // So does a file that an earlier save numbered, unless a different file has its name now.
        for asset in assets where filenames[asset] == nil && asset.name != asset.preferredName {
            if usedNames.insert(asset.name.lowercased()).inserted {
                filenames[asset] = asset.name
            }
        }

        // Every other file keeps its name where it can, and is numbered where it can't.
        for asset in assets where filenames[asset] == nil {
            if usedNames.insert(asset.name.lowercased()).inserted {
                filenames[asset] = asset.name
            } else {
                let filename = asset.name(avoiding: usedNames)
                let numberedAsset = try Quartermaster.shared.stage(asset, filename: filename)
                for key in maps.keys where maps[key]?.asset == asset {
                    maps[key]?.asset = numberedAsset
                }
                for key in tokens.keys where tokens[key]?.asset == asset {
                    tokens[key]?.asset = numberedAsset
                }

                filenames[numberedAsset] = filename
                usedNames.insert(filename.lowercased())
            }
        }

        return filenames
    }

    /// Returns an asset with the URL of its file.
    /// - Parameter asset: Asset to find the file of, which a map or token might not have.
    /// - Returns: Asset with a URL, or `nil` if there's no asset or the file of one in the document can't be found.
    ///
    /// An asset that already has a URL is returned as it is. A file in the document is looked for in the saved
    /// document, then in the package the dungeon was last read from.
    ///
    /// Resolve an asset each time its file is needed: the document can be renamed or moved while open.
    func resolve(_ asset: Asset?) -> Asset? {
        switch asset {
        case let .filename(filename):
            for case let packageURL? in [configuration?.fileURL, readSourceURL] {
                let url = Path.assetsDir.url(for: filename, in: packageURL)
                if FileManager.default.fileExists(atPath: url.filePath) {
                    return .url(url)
                }
            }

            return nil
        case .url, nil:
            return asset
        }
    }

    /// Returns an asset that no longer depends on its file in the document.
    /// - Parameter asset: Asset of a map or token being removed from the dungeon.
    /// - Returns: Asset for a staged copy of a file in the document, otherwise `asset`.
    ///
    /// Each save writes a new package containing only the assets in use, so a removed map or token that's held for
    /// undo has to find its file somewhere else.
    func stage(_ asset: Asset) -> Asset {
        if case .filename = asset, let resolvedAsset = resolve(asset) {
            do {
                return try Quartermaster.shared.stage(resolvedAsset)
            } catch {
                Logger.document.error("Failed to stage \(asset.name): \(error.localizedDescription)")
            }
        }

        return asset
    }
}
