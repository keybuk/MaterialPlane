//
//  Map+URL.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import Foundation
import UniformTypeIdentifiers

extension Map {
    init(id: UUID = UUID(), fromSecurityScopedResource url: URL) throws {
        guard let contentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            throw URLError(.unsupportedURL)
        }

        try self.init(
            id: id,
            name: url.lastPathComponent,
            contentType: contentType,
            fileWrapper: SecurityScopedFileWrapper(url: url),
        )
    }
}
