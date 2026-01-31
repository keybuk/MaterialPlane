//
//  Tool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/6/26.
//

import Foundation

enum Tool: Hashable {
    case select
    case hand
    case grid
    case measure
    case effect(_ effect: Effect)
    case room
}
