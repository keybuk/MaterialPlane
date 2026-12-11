//
//  Token+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import FifthEdition
import Foundation

extension Token: Codable {
    enum CodingKeys: String, CodingKey {
        case position
        case size
        case rotation
        case creature
        case initiative
        case hitPoints
        case token
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        position = try container.decode(CGPoint.self, forKey: .position)
        size = try container.decode(CGSize.self, forKey: .size)
        rotation = try container.decode(CGFloat.self, forKey: .rotation)
        creature = try container.decodeIfPresent(Creature.self, forKey: .creature)
        initiative = try container.decodeIfPresent(Int.self, forKey: .initiative)
        hitPoints = try container.decodeIfPresent(HitPoints.self, forKey: .hitPoints)

        if let token = try container.decodeIfPresent(String.self, forKey: .token) {
            asset = Asset(filename: token)
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(position, forKey: .position)
        try container.encode(size, forKey: .size)
        try container.encode(rotation, forKey: .rotation)
        try container.encodeIfPresent(creature, forKey: .creature)
        try container.encodeIfPresent(initiative, forKey: .initiative)
        try container.encodeIfPresent(hitPoints, forKey: .hitPoints)
        try container.encodeIfPresent(asset?.filename, forKey: .token)
    }
}
