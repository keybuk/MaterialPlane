//
//  Map.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import Foundation
import UniformTypeIdentifiers

nonisolated struct Map: Identifiable {
    typealias ID = UUID
    var id: ID

    var name: String
    var contentType: UTType
    var fileWrapper: FileWrapper?

    var position = CGPoint.zero
    var anchorPoint = CGPoint.center
    var scale = CGSize.square(1)
    var zRotation: CGFloat = 0
}
