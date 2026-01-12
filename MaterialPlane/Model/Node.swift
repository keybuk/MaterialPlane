//
//  Node.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/11/26.
//

import CoreGraphics
import Foundation

struct Node: Codable {
    var size: CGSize?
    var position = CGPoint.zero
    var anchorPoint: CGPoint?
    var scale = CGSize.square(1)
    var zRotation: CGFloat = 0
}
