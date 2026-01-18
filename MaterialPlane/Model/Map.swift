//
//  Map.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import Foundation

struct Map: Identifiable {
    typealias ID = UUID
    var id: ID

    var assetId: Asset.ID

    var position = CGPoint.zero
    var anchorPoint = CGPoint.center
    var scale = CGSize.square(1)
    var zRotation: CGFloat = 0
}

extension Map: Codable {}
