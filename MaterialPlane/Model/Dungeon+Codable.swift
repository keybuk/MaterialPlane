//
//  Dungeon+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import Foundation

extension Dungeon: Codable {
    enum CodingKeys: String, CodingKey {
        case id
        case gridSize
        case selectedTokens
        case camera
    }

    enum CameraCodingKeys: String, CodingKey {
        case dungeonMaster
        case player
    }

    convenience init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(id: container.decode(ID.self, forKey: .id))
        gridSize = try container.decode(CGSize.self, forKey: .gridSize)
        selectedTokens = try container.decodeIfPresent(Set<Token.ID>.self, forKey: .selectedTokens) ?? []

        if let nested = try? container.nestedContainer(keyedBy: CameraCodingKeys.self, forKey: .camera) {
            camera[.dungeonMaster] = try nested.decode(Camera.self, forKey: .dungeonMaster)
            camera[.player] = try nested.decode(Camera.self, forKey: .player)
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(gridSize, forKey: .gridSize)
        try container.encode(selectedTokens, forKey: .selectedTokens)

        var nested = container.nestedContainer(keyedBy: CameraCodingKeys.self, forKey: .camera)
        try nested.encode(camera[.dungeonMaster], forKey: .dungeonMaster)
        try nested.encode(camera[.player], forKey: .player)
    }
}
