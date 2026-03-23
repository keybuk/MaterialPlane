//
//  Map.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import Foundation

nonisolated struct Map {
    /// Position of the map center point.
    var position = CGPoint.zero

    /// Rotation of the map (in radians).
    var rotation: CGFloat = 0

    /// Reference grid square on the map.
    var grid: CGRect?

    /// File wrapper for the map image or video.
    var fileWrapper: FileWrapper!
}

nonisolated extension Map: Equatable {}
