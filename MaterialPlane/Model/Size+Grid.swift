//
//  Size+Grid.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/20/26.
//

import FifthEdition

extension Size {
    /// Number of 5 ft grid squares occupied by creatures of this size.
    var gridSquares: Int {
        switch self {
        case .diminutive, .fine, .medium, .small, .tiny: 1
        case .large: 2
        case .huge: 3
        case .gargantuan: 4
        case .colossal: 4
        case .varies: 1
        }
    }
}
