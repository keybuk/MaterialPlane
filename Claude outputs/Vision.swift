//
//  Vision.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

import CoreGraphics
import Foundation

/// Level of light at a point, or the level at which a point is perceived.
enum LightLevel: Int, Comparable {
    case darkness
    case dim
    case bright

    static func < (lhs: LightLevel, rhs: LightLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// The level one step brighter, as perceived with darkvision.
    var raised: LightLevel {
        LightLevel(rawValue: rawValue + 1) ?? .bright
    }
}

/// A character that can see, and may carry a light.
struct Viewer: Equatable {
    /// Position of the viewer in scene coordinates.
    var position: CGPoint

    /// Radius of bright light shed by a carried light source.
    var brightLightRadius: CGFloat = 0

    /// Radius out to which a carried light source sheds dim light.
    var dimLightRadius: CGFloat = 0

    /// Radius within which dim light is seen as bright, and darkness as dim.
    var darkvisionRadius: CGFloat = 0
}

/// An area with its own base light level.
struct LitArea: Equatable {
    var rect: CGRect
    var level: LightLevel
}

/// Combined vision of a set of viewers.
///
/// This is the reference implementation of the rules. `VisionShader` is a transliteration of ``level(at:)`` into
/// GLSL, and the fog of war is accumulated on the CPU using this type directly.
struct Vision {
    /// Light level outside any lit area.
    var ambient: LightLevel

    /// Area with its own light level. A single rectangle in the spike; a texture of room polygons eventually.
    var room: LitArea

    /// Viewers, at most `VisionShader.maxViewers`.
    var viewers: [Viewer]

    /// Shadow map cast from each viewer.
    var shadowMaps: [ShadowMap]

    /// Distance past a wall that remains visible.
    var bias: CGFloat

    init(ambient: LightLevel,
         room: LitArea,
         viewers: [Viewer],
         walls: [Wall],
         bias: CGFloat,
         maxDistance: CGFloat)
    {
        self.ambient = ambient
        self.room = room
        self.viewers = viewers
        self.bias = bias
        shadowMaps = viewers.map { ShadowMap(origin: $0.position, walls: walls, maxDistance: maxDistance) }
    }

    /// Returns the light level at a point: the base level, raised by any carried light that reaches it.
    func illumination(at point: CGPoint) -> LightLevel {
        var level = ambient
        if room.rect.contains(point) {
            level = max(level, room.level)
        }

        for (viewer, shadowMap) in zip(viewers, shadowMaps) where shadowMap.canSee(point, bias: bias) {
            let distance = hypot(point.x - viewer.position.x, point.y - viewer.position.y)
            if distance < viewer.brightLightRadius {
                level = .bright
            } else if distance < viewer.dimLightRadius {
                level = max(level, .dim)
            }
        }

        return level
    }

    /// Returns the best level at which any viewer perceives a point; ``LightLevel/darkness`` means unseen.
    func level(at point: CGPoint) -> LightLevel {
        let illumination = illumination(at: point)

        var level = LightLevel.darkness
        for (viewer, shadowMap) in zip(viewers, shadowMaps) where shadowMap.canSee(point, bias: bias) {
            let distance = hypot(point.x - viewer.position.x, point.y - viewer.position.y)
            level = max(level, distance < viewer.darkvisionRadius ? illumination.raised : illumination)
        }

        return level
    }
}
