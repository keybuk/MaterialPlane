//
//  ShadowMap.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

import CoreGraphics
import Foundation

/// A line segment that blocks line of sight.
struct Wall: Equatable {
    var start: CGPoint
    var end: CGPoint
}

/// A polar shadow map: the distance to the nearest wall in every direction around an origin.
///
/// The circle around ``origin`` is divided into equal angular bins. Bin 0 starts at -π (due west) and bins proceed
/// counter-clockwise, which matches `fract(atan(y, x) / 2π + 0.5)` in the fragment shader.
struct ShadowMap: Equatable {
    /// Default number of angular bins.
    static let defaultResolution = 2048

    /// Point the map is cast from.
    let origin: CGPoint

    /// Distance stored for directions with no wall, and the largest distance that can be encoded.
    let maxDistance: CGFloat

    /// Distance to the nearest wall for each angular bin.
    private(set) var depths: [CGFloat]

    init(origin: CGPoint,
         walls: [Wall],
         maxDistance: CGFloat,
         resolution: Int = ShadowMap.defaultResolution)
    {
        precondition(resolution > 0, "ShadowMap requires at least one angular bin")

        self.origin = origin
        self.maxDistance = maxDistance
        depths = Array(repeating: maxDistance, count: resolution)

        for wall in walls {
            cast(wall)
        }
    }

    /// Records the distance to a wall in every bin that it spans.
    private mutating func cast(_ wall: Wall) {
        let startX = wall.start.x - origin.x, startY = wall.start.y - origin.y
        let endX = wall.end.x - origin.x, endY = wall.end.y - origin.y
        let wallX = endX - startX, wallY = endY - startY

        // A segment always subtends less than half a turn, so it covers the shorter arc between its endpoints.
        let startAngle = atan2(startY, startX)
        var delta = atan2(endY, endX) - startAngle
        if delta > .pi {
            delta -= 2 * .pi
        } else if delta < -.pi {
            delta += 2 * .pi
        }
        let fromAngle = delta >= 0 ? startAngle : startAngle + delta
        let toAngle = fromAngle + abs(delta)

        // Bin indexes are left unwrapped here so that a wall crossing the ±π seam is a contiguous range.
        let binWidth = 2 * .pi / CGFloat(depths.count)
        let firstBin = Int(((fromAngle + .pi) / binWidth).rounded(.down))
        let lastBin = Int(((toAngle + .pi) / binWidth).rounded(.down))

        for bin in firstBin...lastBin {
            // Cast through the bin center, clamped to the wall's span. The end bins are only partly covered, and
            // clamping gives them the endpoint distance; that is conservative, and stops light leaking through the
            // corner where two walls meet.
            let center = (CGFloat(bin) + 0.5) * binWidth - .pi
            let angle = min(max(center, fromAngle), toAngle)
            let rayX = cos(angle), rayY = sin(angle)

            // Solve origin + t·ray = start + u·wall for t.
            let denominator = rayX * wallY - rayY * wallX
            let distance = if abs(denominator) > 1e-9 {
                (startX * wallY - startY * wallX) / denominator
            } else {
                // Wall seen edge-on.
                min(hypot(startX, startY), hypot(endX, endY))
            }
            guard distance.isFinite, distance > 0 else { continue }

            let index = ((bin % depths.count) + depths.count) % depths.count
            depths[index] = min(depths[index], distance)
        }
    }

    /// Returns the distance to the nearest wall in the direction of a point.
    func depth(toward point: CGPoint) -> CGFloat {
        let turn = atan2(point.y - origin.y, point.x - origin.x) / (2 * .pi) + 0.5
        let fraction = turn - turn.rounded(.down)
        let bin = min(Int(fraction * CGFloat(depths.count)), depths.count - 1)
        return depths[bin]
    }

    /// Returns whether there is line of sight from the origin to a point.
    /// - Parameters:
    ///   - point: Point to test.
    ///   - bias: Distance past a wall that remains visible, so the wall's own artwork is revealed.
    func canSee(_ point: CGPoint, bias: CGFloat = 0) -> Bool {
        hypot(point.x - origin.x, point.y - origin.y) <= depth(toward: point) + bias
    }

    /// The map encoded as one row of RGBA8 pixels.
    ///
    /// Depth is normalized by ``maxDistance`` and stored as a 16-bit value, high byte in red and low byte in green.
    var packedPixels: [UInt8] {
        var pixels: [UInt8] = []
        pixels.reserveCapacity(depths.count * 4)

        for depth in depths {
            let normalized = min(max(depth / maxDistance, 0), 1)
            let value = UInt16((normalized * 65535).rounded())
            pixels.append(UInt8(value >> 8))
            pixels.append(UInt8(value & 0xFF))
            pixels.append(0)
            pixels.append(255)
        }

        return pixels
    }
}
