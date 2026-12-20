//
//  GitHubAsset+Cache.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation

extension GitHubAsset {
    /// URL within the caches directory where this asset will be downloaded to.
    var cacheURL: URL {
        URL.cachesDirectory.appending(path: name, directoryHint: .notDirectory)
    }
}
