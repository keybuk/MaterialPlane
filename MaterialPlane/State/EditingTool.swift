//
//  EditingTool.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/22/25.
//

import SwiftUI

enum EditingTool: Hashable {
    case select
    case hand
    case grid
    case measure
    case effect(_ effect: Effect)
    case room
}
