//
//  Asset+URL.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Foundation
import UniformTypeIdentifiers

extension Asset {
    init(from url: URL) throws {
        guard let contentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            throw URLError(.unsupportedURL)
        }

        self.init(
            id: UUID(),
            name: url.lastPathComponent,
            contentType: contentType,
            url: url,
        )
    }

    init(fromCache path: String) throws {
        let url = URL.applicationSupportDirectory.appending(path: path, directoryHint: .notDirectory)
        guard let contentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            throw URLError(.unsupportedURL)
        }

        self.init(
            id: UUID(),
            name: path,
            contentType: contentType,
            url: url,
        )
    }

    init(fromSecurityScopedResource url: URL) throws {
        guard url.startAccessingSecurityScopedResource() else {
            // FIXME: Don't crash here
            fatalError("Can't access the asset")
        }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let contentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            throw URLError(.unsupportedURL)
        }

        try self.init(
            id: UUID(),
            name: url.lastPathComponent,
            contentType: contentType,
            data: Data(contentsOf: url),
        )
    }
}
