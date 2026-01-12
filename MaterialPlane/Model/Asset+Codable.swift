//
//  Asset+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Foundation
import UniformTypeIdentifiers

extension Asset: Codable {
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case contentType
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: container.decode(UUID.self, forKey: .id),
            name: container.decode(String.self, forKey: .name),
            contentType: container.decode(UTType.self, forKey: .contentType),
        )
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(contentType.identifier, forKey: .contentType)
    }
}
