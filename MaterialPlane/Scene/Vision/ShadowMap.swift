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

/// A polar shadow map: the nearest wall in every direction around an origin.
///
/// The circle around ``origin`` is divided into sectors at the direction of each wall endpoint. No wall begins or
/// ends within a sector, so a single wall is the nearest all the way across it, and the map is exact: the distance
/// to that wall in any direction within the sector follows from the wall's line.
///
/// Walls are assumed not to cross each other, other than by meeting at their endpoints.
///
/// Directions are measured as a fraction of a turn, see ``turn(x:y:)``.
struct ShadowMap: Equatable {
    /// The line of a wall, relative to the origin of the map.
    struct Line: Equatable {
        /// Direction from the origin perpendicular to the wall.
        var normal: CGFloat

        /// Perpendicular distance from the origin to the wall.
        var distance: CGFloat
    }

    /// A range of directions across which the same wall is the nearest.
    struct Sector: Equatable {
        /// First direction in the sector.
        var start: CGFloat

        /// Direction the sector extends up to.
        var end: CGFloat

        /// Line of the nearest wall, or `nil` if there is no wall within the maximum distance.
        var line: Line?
    }

    /// Default number of angular bins when packed into pixels.
    static let defaultResolution = 8192

    /// Number of rows of pixels the map packs into.
    static let packedRows = 5

    /// Point the map is cast from.
    let origin: CGPoint

    /// Distance beyond which walls are ignored, and the largest distance that can be packed.
    let maxDistance: CGFloat

    /// Sectors in order of direction, covering the whole circle.
    private(set) var sectors: [Sector]

    /// Returns the direction of a vector as a fraction of a turn.
    ///
    /// Directions start at 0 due west and proceed counter-clockwise up to, but not including, 1. This matches
    /// `fract(atan(y, x) / 2π + 0.5)` in the fragment shader.
    static func turn(x: CGFloat, y: CGFloat) -> CGFloat {
        let turn = atan2(y, x) / (2 * .pi) + 0.5
        return turn - turn.rounded(.down)
    }

    /// Returns the angle in radians, as used by trigonometric functions, of a direction.
    static func angle(ofTurn turn: CGFloat) -> CGFloat {
        (turn - 0.5) * 2 * .pi
    }

    init(origin: CGPoint, walls: [Wall], maxDistance: CGFloat) {
        self.origin = origin
        self.maxDistance = maxDistance

        // The nearest wall can only change at the direction of a wall endpoint. The circle is also split at
        // direction 0 so that no sector wraps around.
        var turns: [CGFloat] = [0]
        for wall in walls {
            for point in [wall.start, wall.end] where point != origin {
                turns.append(Self.turn(x: point.x - origin.x, y: point.y - origin.y))
            }
        }
        turns.sort()

        sectors = []
        for (index, start) in turns.enumerated() {
            let end = index + 1 < turns.count ? turns[index + 1] : 1
            guard end - start > 1e-12 else { continue }

            let line = Self.nearestLine(from: origin,
                                        toward: (start + end) / 2,
                                        walls: walls,
                                        maxDistance: maxDistance)
            sectors.append(Sector(start: start, end: end, line: line))
        }
    }

    /// Returns the line of the nearest wall in a direction.
    private static func nearestLine(from origin: CGPoint,
                                    toward turn: CGFloat,
                                    walls: [Wall],
                                    maxDistance: CGFloat)
        -> Line?
    {
        let angle = angle(ofTurn: turn)
        let rayX = cos(angle), rayY = sin(angle)

        var nearestLine: Line?
        var nearestDistance = maxDistance
        for wall in walls {
            let startX = wall.start.x - origin.x, startY = wall.start.y - origin.y
            let wallX = wall.end.x - wall.start.x, wallY = wall.end.y - wall.start.y

            // Solve origin + distance·ray = start + along·wall.
            let denominator = rayX * wallY - rayY * wallX
            guard abs(denominator) > 1e-12 else { continue }
            let distance = (startX * wallY - startY * wallX) / denominator
            let along = (startX * rayY - startY * rayX) / denominator
            guard distance > 0, distance < nearestDistance, along >= 0, along <= 1 else { continue }

            // Unit normal of the wall, facing away from the origin.
            let length = hypot(wallX, wallY)
            var normalX = wallY / length, normalY = -wallX / length
            var normalDistance = startX * normalX + startY * normalY
            if normalDistance < 0 {
                normalX = -normalX
                normalY = -normalY
                normalDistance = -normalDistance
            }

            nearestLine = Line(normal: Self.turn(x: normalX, y: normalY), distance: normalDistance)
            nearestDistance = distance
        }

        return nearestLine
    }

    /// Returns the sector containing a direction.
    func sector(atTurn turn: CGFloat) -> Sector {
        sectors.last { $0.start <= turn } ?? sectors[0]
    }

    /// Returns the distance to the nearest wall in the direction of a point.
    func depth(toward point: CGPoint) -> CGFloat {
        let x = point.x - origin.x, y = point.y - origin.y
        let distance = hypot(x, y)
        guard distance > 0, let line = sector(atTurn: Self.turn(x: x, y: y)).line else { return maxDistance }

        // The distance along the ray is the perpendicular distance over the cosine of the angle between them.
        let normalAngle = Self.angle(ofTurn: line.normal)
        let cosine = (x * cos(normalAngle) + y * sin(normalAngle)) / distance
        guard cosine > 0 else { return maxDistance }
        return min(line.distance / cosine, maxDistance)
    }

    /// Returns whether there is line of sight from the origin to a point.
    /// - Parameters:
    ///   - point: Point to test.
    ///   - bias: Distance past a wall that remains visible, so the wall's own artwork is revealed.
    func canSee(_ point: CGPoint, bias: CGFloat = 0) -> Bool {
        hypot(point.x - origin.x, point.y - origin.y) <= depth(toward: point) + bias
    }

    /// Returns the map packed into rows of RGBA8 pixels, for sampling by a fragment shader.
    ///
    /// The circle is divided into equal bins, one per column. SpriteKit only gives shaders 8-bit textures, so each
    /// value is stored as a 24-bit fraction across the red, green, and blue of a pixel. A bin has room for two
    /// lines and the direction at which the first gives way to the second, so remains exact as long as no more than
    /// one sector boundary falls within it; further boundaries within the same bin are ignored. The rows are:
    ///
    /// 0. direction of the normal of the first line,
    /// 1. distance of the first line, as a fraction of ``maxDistance``,
    /// 2. direction of the normal of the second line,
    /// 3. distance of the second line, as a fraction of ``maxDistance``,
    /// 4. direction at which the second line takes over from the first.
    ///
    /// Where there is no wall the line is at ``maxDistance``.
    ///
    /// - Parameter resolution: Number of bins.
    /// - Returns: ``packedRows`` rows of `resolution` pixels, first row first.
    func packedPixels(resolution: Int = ShadowMap.defaultResolution) -> [UInt8] {
        precondition(resolution > 0, "ShadowMap requires at least one angular bin")

        var pixels = [UInt8](repeating: 255, count: Self.packedRows * resolution * 4)
        func pack(_ fraction: CGFloat, row: Int, bin: Int) {
            let value = UInt32((min(max(fraction, 0), 1) * 16_777_215).rounded())
            let index = (row * resolution + bin) * 4
            pixels[index] = UInt8(value >> 16)
            pixels[index + 1] = UInt8((value >> 8) & 0xFF)
            pixels[index + 2] = UInt8(value & 0xFF)
        }

        var sectorIndex = 0
        for bin in 0..<resolution {
            let binStart = CGFloat(bin) / CGFloat(resolution)
            let binEnd = CGFloat(bin + 1) / CGFloat(resolution)

            while sectors[sectorIndex].end <= binStart, sectorIndex + 1 < sectors.count {
                sectorIndex += 1
            }

            let first = sectors[sectorIndex]
            var second = first
            var split = binStart
            if first.end < binEnd, sectorIndex + 1 < sectors.count {
                second = sectors[sectorIndex + 1]
                split = first.end
            }

            pack(first.line?.normal ?? 0, row: 0, bin: bin)
            pack((first.line?.distance ?? maxDistance) / maxDistance, row: 1, bin: bin)
            pack(second.line?.normal ?? 0, row: 2, bin: bin)
            pack((second.line?.distance ?? maxDistance) / maxDistance, row: 3, bin: bin)
            pack(split, row: 4, bin: bin)
        }

        return pixels
    }
}
