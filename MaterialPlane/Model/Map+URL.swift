//
//  Map+URL.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import Foundation

extension Map {
    init(fromSecurityScopedResource url: URL) throws {
        guard let contentType = url.contentType else {
            throw URLError(.unsupportedURL)
        }

        try self.init(
            name: url.lastPathComponent,
            contentType: contentType,
            fileWrapper: SecurityScopedFileWrapper(url: url),
        )
    }
}
