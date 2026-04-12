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
        case camera
    }

    convenience init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            gridSize: try container.decode(CGSize.self, forKey: .gridSize),
            camera: try container.decode(Cameras.self, forKey: .camera),
            selection: try container.decode(OrderedSet<Key>.self, forKey: .selection),
        )
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(gridSize, forKey: .gridSize)
        try container.encode(selection, forKey: .selection)
        try container.encode(camera, forKey: .camera)
    }
}

extension Dungeon.Cameras: Codable {
    enum CodingKeys: String, CodingKey {
        case dungeonMaster
        case player
    }

    init(from decoder: any Decoder) throws {
        let nested = try decoder.container(keyedBy: CodingKeys.self)
        self[.dungeonMaster] = try nested.decode(Camera.self, forKey: .dungeonMaster)
        self[.player] = try nested.decode(Camera.self, forKey: .player)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self[.dungeonMaster], forKey: .dungeonMaster)
        try container.encode(self[.player], forKey: .player)
    }
}
