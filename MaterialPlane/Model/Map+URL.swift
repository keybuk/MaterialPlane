//
//  Map+URL.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import Foundation

@MainActor
extension Map {
    /// Create a Map from the contents of a URL.
    /// - Parameter url: URL containing the map contents
    ///
    /// `url` is expected to be security scoped from outside the sandbox. A copy of the file is staged for the map.
    init(fromSecurityScopedResource url: URL) throws {
        try self.init(
            asset: Quartermaster.shared.stage(.url(url)),
        )
    }
}
