//
//  URL+Type.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/21/26.
//

import Foundation
import UniformTypeIdentifiers

nonisolated extension URL {
    /// Content type of the path at the URL.
    var contentType: UTType? {
        (try? resourceValues(forKeys: [.contentTypeKey]).contentType)
            ?? UTType(filenameExtension: pathExtension)
    }
}
