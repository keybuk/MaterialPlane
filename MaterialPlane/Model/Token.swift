//
//  Token.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import FifthEdition
import Foundation

nonisolated struct Token: Identifiable {
    typealias ID = UUID
    var id: ID

    var creature: Creature?

    var name: String
    var fileWrapper: FileWrapper?

    var position = CGPoint.zero
    var size = CGSize.zero
    var anchorPoint = CGPoint.center
    var zRotation: CGFloat = 0

    var frame: CGRect {
        // FIXME: Doesn't take into account anchorPoint or zRotation; but then neither does TokenNode.
        CGRect(origin: position, size: size)
    }
}
