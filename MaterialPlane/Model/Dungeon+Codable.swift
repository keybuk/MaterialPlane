//
//  Dungeon+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Foundation

// Non-isolated because this only encodes and decodes `id` which is a read-only property.
extension Dungeon: nonisolated Codable {
    enum CodingKeys: String, CodingKey {
        case id
        case camera
    }

    convenience init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(id: container.decode(ID.self, forKey: .id))
        camera = try container.decode(Node.self, forKey: .camera)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(camera, forKey: .camera)
    }
}
