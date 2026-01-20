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
        case camera
        case gridSize
    }

    enum CameraCodingKeys: String, CodingKey {
        case position
        case scale
        case zRotation
    }

    convenience init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(id: container.decode(ID.self, forKey: .id))
        gridSize = try container.decode(CGSize.self, forKey: .gridSize)

        let nestedContainer = try container.nestedContainer(keyedBy: CameraCodingKeys.self, forKey: .camera)
        cameraPosition = try nestedContainer.decode(CGPoint.self, forKey: .position)
        cameraScale = try nestedContainer.decode(CGSize.self, forKey: .scale)
        cameraZRotation = try nestedContainer.decode(CGFloat.self, forKey: .zRotation)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(gridSize, forKey: .gridSize)

        var nestedContainer = container.nestedContainer(keyedBy: CameraCodingKeys.self, forKey: .camera)
        try nestedContainer.encode(cameraPosition, forKey: .position)
        try nestedContainer.encode(cameraScale, forKey: .scale)
        try nestedContainer.encode(cameraZRotation, forKey: .zRotation)
    }
}
