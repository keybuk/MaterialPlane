//
//  Asset.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import Foundation
import UniformTypeIdentifiers

struct Asset: Identifiable {
    typealias ID = UUID
    var id: ID

    var name: String
    var contentType: UTType

    var data: Data?

    var path: String {
        "\(id).\(contentType.preferredFilenameExtension!)"
    }

    init(id: UUID, name: String, contentType: UTType, data: Data? = nil) {
        self.id = id
        self.name = name
        self.contentType = contentType
        self.data = data
    }
}
