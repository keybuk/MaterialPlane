//
//  Token.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import FifthEdition
import Foundation

struct Token: Codable, Identifiable {
    typealias ID = UUID
    var id: ID = UUID()

    var assetId: Asset.ID?
    var node = Node(anchorPoint: .bottomLeft)

    var creature: Creature?
}
