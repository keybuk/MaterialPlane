//
//  Map+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import Foundation
import UniformTypeIdentifiers

nonisolated extension Map: Codable {
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case contentType
        case position
        case anchorPoint
        case scale
        case zRotation
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        contentType = try container.decode(UTType.self, forKey: .contentType)
        position = try container.decode(CGPoint.self, forKey: .position)
        anchorPoint = try container.decode(CGPoint.self, forKey: .anchorPoint)
        scale = try container.decode(CGSize.self, forKey: .scale)
        zRotation = try container.decode(CGFloat.self, forKey: .zRotation)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(contentType.identifier, forKey: .contentType)
        try container.encode(position, forKey: .position)
        try container.encode(anchorPoint, forKey: .anchorPoint)
        try container.encode(scale, forKey: .scale)
        try container.encode(zRotation, forKey: .zRotation)
    }
}
