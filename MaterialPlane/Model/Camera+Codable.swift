//
//  Camera+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/20/26.
//

import Foundation

nonisolated extension Camera: Codable {
    enum CodingKeys: String, CodingKey {
        case position
        case scale
        case zRotation
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        position = try container.decode(CGPoint.self, forKey: .position)
        scale = try container.decode(CGSize.self, forKey: .scale)
        zRotation = try container.decode(CGFloat.self, forKey: .zRotation)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(position, forKey: .position)
        try container.encode(scale, forKey: .scale)
        try container.encode(zRotation, forKey: .zRotation)
    }
}
