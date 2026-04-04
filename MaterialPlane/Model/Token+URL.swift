//
//  Token+URL.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/20/26.
//

import Foundation

nonisolated extension Token {
    /// Create a Token from the contents of a URL.
    /// - Parameter url: URL containing the token image.
    ///
    /// `url` is expected to be security scoped from outside the sandbox.
    init(fromSecurityScopedResource url: URL) throws {
        try self.init(
            fileWrapper: SecurityScopedFileWrapper(url: url),
        )
    }
}
