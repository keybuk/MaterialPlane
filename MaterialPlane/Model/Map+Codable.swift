//
//  Map+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import Foundation

nonisolated extension Map: Codable {
    enum CodingKeys: String, CodingKey {
        case position
        case rotation
        case grid
        case map
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        position = try container.decode(CGPoint.self, forKey: .position)
        rotation = try container.decode(CGFloat.self, forKey: .rotation)
        grid = try container.decodeIfPresent(CGRect.self, forKey: .grid)

        if let map = try container.decodeIfPresent(String.self, forKey: .map) {
            fileWrapper = FileWrapper(regularFileWithContents: Data())
            fileWrapper.filename = map
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(position, forKey: .position)
        try container.encode(rotation, forKey: .rotation)
        try container.encodeIfPresent(grid, forKey: .grid)
        try container.encodeIfPresent(fileWrapper.filename, forKey: .map)
    }
}
