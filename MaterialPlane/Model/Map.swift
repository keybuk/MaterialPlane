//
//  Map.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import Foundation

struct Map {
    /// Position of the map center point.
    var position = CGPoint.zero

    /// Rotation of the map (in radians).
    var rotation: CGFloat = 0

    /// Reference grid square on the map.
    var grid: CGRect?

    /// Size of reference grid.
    var gridSize: CGSize?

    /// File wrapper for the map image or video.
    var fileWrapper: FileWrapper!
}

extension Map: Equatable {}
