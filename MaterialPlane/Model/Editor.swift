//
//  Editor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

@Observable
class Editor {
    enum Tool: Hashable {
        case select
        case hand
        case grid
        case measure
        case effect(_ effect: Effect)
        case room
    }

    // FIXME: Probably becomes Effect.Type once we have that model.
    enum Effect {
        case cone
        case cube
        case cylinder
        case emanation
        case line
        case lineOfSight
        case sphere
    }

    var tool: Tool = .hand

    var showMapImporter: Bool = false
    var showPlayerScreen: Bool = false
}
