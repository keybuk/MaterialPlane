//
//  Token.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import FifthEdition
import Foundation

struct Token: Identifiable {
    typealias ID = UUID
    var id: ID

    var assetId: Asset.ID
    var position = CGPoint.zero

    var creature: Creature?
}

extension Token: Codable {}
