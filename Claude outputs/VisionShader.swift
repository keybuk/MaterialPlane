//
//  VisionShader.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

import Foundation

/// Fragment shader that renders a map according to what the viewers can see.
///
/// SpriteKit uniforms can't be arrays, so each viewer gets its own uniforms and the per-viewer code is generated
/// unrolled instead of looped. SpriteKit declares the uniforms itself; the source must not.
///
/// Uniforms:
/// - `u_origin`, `u_axis_u`, `u_axis_v` (vec2): scene position of texture coordinate (0, 0), and the scene vectors
///   spanned by u and v going from 0 to 1.
/// - `u_texel` (vec2): size of one map texel in texture coordinates.
/// - `u_ambient` (float): base light level; 0 darkness, 1 dim, 2 bright.
/// - `u_room` (vec4): lit area as (minX, minY, maxX, maxY) in scene coordinates; `u_room_level` (float) its level.
/// - `u_depth` (texture): shadow maps, see ``depthRow(for:)``; `u_max_distance` (float) the depth they normalize by.
/// - `u_bias` (float): distance past a wall that remains visible.
/// - `u_fog` (texture): accumulated fog of war for this map, red channel.
/// - `u_viewerN` (vec4): (x, y, darkvision radius, active); `u_lightN` (vec2): (bright radius, dim radius).
enum VisionShader {
    /// Number of viewers the generated shader supports.
    static let maxViewers = 4

    /// Number of rows in the depth texture.
    ///
    /// Each viewer's shadow map is stored twice, mirrored about the middle of the texture, so sampling returns the
    /// same viewer whether or not SpriteKit flips the texture vertically.
    static let depthRows = maxViewers * 2

    /// Returns the v texture coordinate of a viewer's row in the depth texture.
    static func depthRow(for index: Int) -> Float {
        (Float(index) + 0.5) / Float(depthRows)
    }

    static func viewerUniform(_ index: Int) -> String {
        "u_viewer\(index)"
    }

    static func lightUniform(_ index: Int) -> String {
        "u_light\(index)"
    }

    /// GLSL source of the shader.
    static let source: String = {
        var lines: [String] = []

        lines.append("""
        float luma(vec3 color) {
            return dot(color, vec3(0.299, 0.587, 0.114));
        }

        // Returns 1.0 if a viewer has line of sight along the offset to the fragment.
        float sight(vec2 offset, float row) {
            float turn = fract(atan(offset.y, offset.x) / 6.28318530718 + 0.5);
            vec4 texel = texture2D(u_depth, vec2(turn, row));
            float depth = (texel.r * 65280.0 + texel.g * 255.0) / 65535.0 * u_max_distance;
            return step(length(offset), depth + u_bias);
        }

        // Sobel edge detection on the map, used to draw previously seen areas as outlines.
        float outline(vec2 uv) {
            float tl = luma(texture2D(u_texture, uv + u_texel * vec2(-1.0, 1.0)).rgb);
            float tc = luma(texture2D(u_texture, uv + u_texel * vec2(0.0, 1.0)).rgb);
            float tr = luma(texture2D(u_texture, uv + u_texel * vec2(1.0, 1.0)).rgb);
            float ml = luma(texture2D(u_texture, uv + u_texel * vec2(-1.0, 0.0)).rgb);
            float mr = luma(texture2D(u_texture, uv + u_texel * vec2(1.0, 0.0)).rgb);
            float bl = luma(texture2D(u_texture, uv + u_texel * vec2(-1.0, -1.0)).rgb);
            float bc = luma(texture2D(u_texture, uv + u_texel * vec2(0.0, -1.0)).rgb);
            float br = luma(texture2D(u_texture, uv + u_texel * vec2(1.0, -1.0)).rgb);
            float gx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl);
            float gy = (tl + 2.0 * tc + tr) - (bl + 2.0 * bc + br);
            return smoothstep(0.15, 0.5, length(vec2(gx, gy)));
        }

        void main() {
            vec4 map = texture2D(u_texture, v_tex_coord);
            vec2 p = u_origin + v_tex_coord.x * u_axis_u + v_tex_coord.y * u_axis_v;

            // Illumination: the base level, raised by any carried light that reaches the fragment.
            float lit = u_ambient;
            if (p.x >= u_room.x && p.y >= u_room.y && p.x < u_room.z && p.y < u_room.w) {
                lit = max(lit, u_room_level);
            }
        """)

        for index in 0..<maxViewers {
            let row = String(format: "%.6f", depthRow(for: index))
            lines.append("""

                vec2 offset\(index) = p - u_viewer\(index).xy;
                float distance\(index) = length(offset\(index));
                float sight\(index) = u_viewer\(index).w * sight(offset\(index), \(row));
                if (sight\(index) > 0.5) {
                    if (distance\(index) < u_light\(index).x) {
                        lit = 2.0;
                    } else if (distance\(index) < u_light\(index).y) {
                        lit = max(lit, 1.0);
                    }
                }
            """)
        }

        lines.append("""

            // Sight: the best level at which any viewer perceives the fragment; darkvision raises it one step.
            float level = 0.0;
        """)

        for index in 0..<maxViewers {
            lines.append("""
                float seen\(index) = distance\(index) < u_viewer\(index).z ? min(lit + 1.0, 2.0) : lit;
                level = max(level, sight\(index) * seen\(index));
            """)
        }

        lines.append("""

            vec3 color;
            if (level > 1.5) {
                // Bright light: full color.
                color = map.rgb;
            } else if (level > 0.5) {
                // Dim light: greyscale.
                color = vec3(luma(map.rgb));
            } else {
                // Unseen: outlines where previously revealed, otherwise black.
                float fog = smoothstep(0.4, 0.6, texture2D(u_fog, v_tex_coord).r);
                color = vec3(fog * outline(v_tex_coord)) * map.a;
            }

            gl_FragColor = vec4(color, map.a);
        }
        """)

        return lines.joined(separator: "\n")
    }()
}
