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
        guard url.startAccessingSecurityScopedResource() else {
            throw URLError(.noPermissionsToReadFile)
        }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let contentType = try url.resourceValues(forKeys: [.contentTypeKey]).contentType,
              let preferredFilenameExtension = contentType.preferredFilenameExtension
        else {
            throw URLError(.unsupportedURL)
        }

        // FIXME: cleanup temporary URLs
        let tempPath = "\(id.uuidString).\(preferredFilenameExtension)"
        let tempURL = URL.temporaryDirectory.appending(path: tempPath, directoryHint: .notDirectory)
        try FileManager.default.copyItem(at: url, to: tempURL)

        let tempFileWrapper = try FileWrapper(url: tempURL)
        tempFileWrapper.preferredFilename = url.lastPathComponent

        self.init(
            id: id,
            name: url.lastPathComponent,
            contentType: contentType,
            fileWrapper: tempFileWrapper,
        )
    }
}
