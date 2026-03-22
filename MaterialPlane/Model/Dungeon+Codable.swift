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

    enum CameraCodingKeys: String, CodingKey {
        case dungeonMaster
        case player
    }

    convenience init(from decoder: any Decoder) throws {
        self.init()

        let container = try decoder.container(keyedBy: CodingKeys.self)
        gridSize = try container.decode(CGSize.self, forKey: .gridSize)
        selection = try container.decode(OrderedSet<Key>.self, forKey: .selection)

        let nested = try container.nestedContainer(keyedBy: CameraCodingKeys.self, forKey: .camera)
        camera[.dungeonMaster] = try nested.decode(Camera.self, forKey: .dungeonMaster)
        camera[.player] = try nested.decode(Camera.self, forKey: .player)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(gridSize, forKey: .gridSize)
        try container.encode(selection, forKey: .selection)

        var nested = container.nestedContainer(keyedBy: CameraCodingKeys.self, forKey: .camera)
        try nested.encode(camera[.dungeonMaster], forKey: .dungeonMaster)
        try nested.encode(camera[.player], forKey: .player)
    }
}
