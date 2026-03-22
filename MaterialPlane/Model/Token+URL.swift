//
//  Token+URL.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/20/26.
//

import Foundation

extension Token {
    init(fromSecurityScopedResource url: URL) throws {
        try self.init(
            fileWrapper: SecurityScopedFileWrapper(url: url),
        )
    }
}
