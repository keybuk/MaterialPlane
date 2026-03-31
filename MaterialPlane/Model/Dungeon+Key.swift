//
//  Dungeon+Key.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/30/26.
//

import Foundation

extension Dungeon {
    /// Identifying key for maps and tokens.
    typealias Key = UUID
}

nonisolated extension Dungeon.Key {
    /// SpriteKit node name for the key.
    var nodeName: String {
        uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
    }
}
