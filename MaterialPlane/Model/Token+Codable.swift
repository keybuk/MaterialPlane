//
//  Token+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import FifthEdition
import Foundation

nonisolated extension Token: Codable {
    enum CodingKeys: String, CodingKey {
        case creature
        case name
        case position
        case size
        case anchorPoint
        case zRotation
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        creature = try container.decodeIfPresent(Creature.self, forKey: .creature)
        name = try container.decode(String.self, forKey: .name)
        position = try container.decode(CGPoint.self, forKey: .position)
        size = try container.decode(CGSize.self, forKey: .size)
        anchorPoint = try container.decode(CGPoint.self, forKey: .anchorPoint)
        zRotation = try container.decode(CGFloat.self, forKey: .zRotation)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(creature, forKey: .creature)
        try container.encode(name, forKey: .name)
        try container.encode(position, forKey: .position)
        try container.encode(size, forKey: .size)
        try container.encode(anchorPoint, forKey: .anchorPoint)
        try container.encode(zRotation, forKey: .zRotation)
    }
}
