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

    /// Image or video file for the map.
    var asset: Asset!
}

extension Map: Equatable {}
