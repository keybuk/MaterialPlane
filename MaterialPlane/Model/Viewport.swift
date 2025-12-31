//
//  Viewport.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/17/25.
//

import SwiftUI

@Observable
class Viewport {
    var isActualSize: Bool = false
    var isFitted: Bool = false

    enum Commands {
        case zoomIn
        case zoomOut
        case zoomToActualSize
        case zoomToFit
        case rotateLeft
        case rotateRight
    }

    var commands: [Commands] = []

    func zoomIn() {
        commands.append(.zoomIn)
    }

    func zoomOut() {
        commands.append(.zoomOut)
    }

    func zoomToActualSize() {
        commands.append(.zoomToActualSize)
    }

    func zoomToFit() {
        commands.append(.zoomToFit)
    }

    func rotateLeft() {
        commands.append(.rotateLeft)
    }

    func rotateRight() {
        commands.append(.rotateRight)
    }
}
