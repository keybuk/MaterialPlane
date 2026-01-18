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

    var path: String {
        "\(id.uuidString).\(contentType.preferredFilenameExtension!)"
    }

    var url: URL?
    var fileWrapper: FileWrapper?

    private var _data: Data?
    var data: Data? {
        get {
            if let _data {
                _data
            } else if let url {
                try? Data(contentsOf: url)
            } else if let fileData = fileWrapper?.regularFileContents {
                fileData
            } else {
                nil
            }
        }

        set {
            _data = newValue
        }
    }

    init(id: UUID, name: String, contentType: UTType, url: URL? = nil, data: Data? = nil) {
        self.id = id
        self.name = name
        self.contentType = contentType
        if let url { self.url = url }
        if let data { self.data = data }
    }
}
