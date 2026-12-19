//
//  Dungeon+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Foundation
import OrderedCollections

extension Dungeon: Codable {
    enum CodingKeys: String, CodingKey {
        case gridSize
        case selection
        case cameras = "camera"
    }

    convenience init(from decoder: any Decoder) throws {
        self.init()

        let container = try decoder.container(keyedBy: CodingKeys.self)
        gridSize = try container.decode(CGSize.self, forKey: .gridSize)
        cameras = try container.decode(Cameras.self, forKey: .cameras)
        selection = try container.decode(OrderedSet<Key>.self, forKey: .selection)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(gridSize, forKey: .gridSize)
        try container.encode(selection, forKey: .selection)
        try container.encode(cameras, forKey: .cameras)
    }
}
