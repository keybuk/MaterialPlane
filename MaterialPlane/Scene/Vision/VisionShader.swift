//
//  VisionShader.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

import Foundation

/// Fragment shaders that render a map according to what the viewers can see, and accumulate its fog of war.
///
/// SpriteKit translates the GLSL to Metal, which shapes how the source has to be written:
/// - Uniforms can't be arrays, so each viewer gets its own uniforms and the per-viewer code is generated unrolled
///   instead of looped.
/// - Uniforms and textures become parameters of the fragment function, so only `main` can refer to them. A helper
///   function that does fails to compile, and SpriteKit then silently draws the sprite unshaded.
/// - Textures are 8 bits per channel whatever pixel format they are created with, so the shadow maps are packed
///   as 24-bit fractions, see `ShadowMap.packedPixels(resolution:)`.
/// - Textures passed as uniforms are filtered linearly whatever their filtering mode, so packed values have to be
///   sampled at the exact center of a texel.
/// - Assigning `gl_FragColor` returns from the function, so it has to be the last statement.
/// - SpriteKit declares the uniforms itself; the source must not.
///
/// Everything is computed as coverage, from 0 to 1, rather than as a yes or no, so that every edge is antialiased:
/// the edges of shadows, of light and darkvision radii, and of the lit room. Coverage ramps across `u_pixel`.
///
/// Uniforms of both shaders:
/// - `u_origin`, `u_axis_u`, `u_axis_v` (vec2): scene position of texture coordinate (0, 0), and the scene vectors
///   spanned by u and v going from 0 to 1.
/// - `u_pixel` (float): distance in the scene across which edges are antialiased; the size of a screen pixel.
/// - `u_ambient` (float): base light level; 0 darkness, 1 dim, 2 bright.
/// - `u_room` (vec4): lit area as (minX, minY, maxX, maxY) in scene coordinates; `u_room_level` (float) its level.
/// - `u_depth` (texture): packed shadow maps, see ``depthRow(forViewer:row:)``; `u_max_distance` (float) the
///   distance they are packed as a fraction of.
/// - `u_bias` (float): distance past a wall that remains visible.
/// - `u_viewerN` (vec4): (x, y, darkvision radius, active); `u_lightN` (vec2): (bright radius, dim radius).
///
/// Uniforms of ``mapSource`` only:
/// - `u_texel` (vec2): size of one map texel in texture coordinates.
/// - `u_fog` (texture): accumulated fog of war for this map, red channel.
///
/// Uniforms of ``fogSource`` only:
/// - `u_fog_texel` (vec2): distance in texture coordinates, at least the size of one fog texel, by which the
///   revealed area is kept inside the vision.
enum VisionShader {
    /// Number of viewers the generated shaders support.
    static let maxViewers = 4

    /// Number of rows in the depth texture.
    static let depthRows = maxViewers * ShadowMap.packedRows

    /// Returns the v texture coordinate of a row of a viewer's packed shadow map in the depth texture.
    static func depthRow(forViewer index: Int, row: Int) -> Float {
        (Float(index * ShadowMap.packedRows + row) + 0.5) / Float(depthRows)
    }

    static func viewerUniform(_ index: Int) -> String {
        "u_viewer\(index)"
    }

    static func lightUniform(_ index: Int) -> String {
        "u_light\(index)"
    }

    /// GLSL functions used by both shaders; none may refer to a uniform.
    private static let functions = """
    // Returns the 24-bit fraction packed into the red, green, and blue of a texel.
    float unpack(vec4 texel) {
        return dot(floor(texel.rgb * 255.0 + 0.5), vec3(65536.0, 256.0, 1.0)) / 16777215.0;
    }

    // Returns the coverage of a pixel that is `inside` an edge by a signed distance.
    float coverage(float inside, float pixel) {
        return clamp(inside / pixel + 0.5, 0.0, 1.0);
    }
    """

    /// Returns GLSL statements that compute how a point is perceived.
    ///
    /// This follows the same rules as `Vision.level(at:)`, with coverage in place of a yes or no.
    ///
    /// - Parameters:
    ///   - uv: GLSL expression for the texture coordinate of the point.
    ///   - suffix: Suffix for the names of the variables declared, so the statements can be repeated in a function.
    /// - Returns: Statements declaring `bright<suffix>`, the coverage perceived in bright light, and `dim<suffix>`,
    ///   the coverage perceived in at least dim light.
    private static func perceptionStatements(uv: String, suffix: String = "") -> String {
        var lines: [String] = []

        lines.append("""
            vec2 uv\(suffix) = \(uv);
            vec2 p\(suffix) = u_origin + uv\(suffix).x * u_axis_u + uv\(suffix).y * u_axis_v;

            // Illumination: the base level, raised by the lit room, then by any carried light that reaches the point.
            float room\(suffix) = coverage(p\(suffix).x - u_room.x, u_pixel) * coverage(u_room.z - p\(suffix).x, u_pixel)
                * coverage(p\(suffix).y - u_room.y, u_pixel) * coverage(u_room.w - p\(suffix).y, u_pixel);
            float litBright\(suffix) = max(step(1.5, u_ambient), room\(suffix) * step(1.5, u_room_level));
            float litDim\(suffix) = max(step(0.5, u_ambient), room\(suffix) * step(0.5, u_room_level));
        """)

        for index in 0..<maxViewers {
            let name = "\(suffix)\(index)"
            let rows = (0..<ShadowMap.packedRows).map { String(format: "%.6f", depthRow(forViewer: index, row: $0)) }
            let resolution = ShadowMap.defaultResolution
            lines.append("""

                // Viewer \(index): line of sight from its shadow map. The bin of the shadow map for this direction
                // holds two wall lines, and the direction at which the first gives way to the second. The point is
                // in sight of each by its distance in front of the line, and the two are blended by its distance
                // across the split between them. The bin is sampled at the exact center of its texels, since the
                // texture is filtered and the packed values of neighboring bins can't be blended.
                vec2 offset\(name) = p\(suffix) - u_viewer\(index).xy;
                float distance\(name) = length(offset\(name));
                float turn\(name) = fract(atan(offset\(name).y, offset\(name).x) / 6.28318530718 + 0.5);
                float bin\(name) = (floor(turn\(name) * \(resolution).0) + 0.5) / \(resolution).0;
                float firstNormal\(name) = (unpack(texture2D(u_depth, vec2(bin\(name), \(rows[0])))) - 0.5) * 6.28318530718;
                float firstDistance\(name) = unpack(texture2D(u_depth, vec2(bin\(name), \(rows[1])))) * u_max_distance;
                float secondNormal\(name) = (unpack(texture2D(u_depth, vec2(bin\(name), \(rows[2])))) - 0.5) * 6.28318530718;
                float secondDistance\(name) = unpack(texture2D(u_depth, vec2(bin\(name), \(rows[3])))) * u_max_distance;
                float split\(name) = (unpack(texture2D(u_depth, vec2(bin\(name), \(rows[4])))) - 0.5) * 6.28318530718;
                float firstSight\(name) = coverage(firstDistance\(name) + u_bias
                    - dot(offset\(name), vec2(cos(firstNormal\(name)), sin(firstNormal\(name)))), u_pixel);
                float secondSight\(name) = coverage(secondDistance\(name) + u_bias
                    - dot(offset\(name), vec2(cos(secondNormal\(name)), sin(secondNormal\(name)))), u_pixel);
                float across\(name) = cos(split\(name)) * offset\(name).y - sin(split\(name)) * offset\(name).x;
                float sight\(name) = u_viewer\(index).w
                    * mix(firstSight\(name), secondSight\(name), coverage(across\(name), u_pixel));

                // The light it carries.
                litBright\(suffix) = max(litBright\(suffix), sight\(name) * step(0.5, u_light\(index).x)
                    * coverage(u_light\(index).x - distance\(name), u_pixel));
                litDim\(suffix) = max(litDim\(suffix), sight\(name) * step(0.5, u_light\(index).y)
                    * coverage(u_light\(index).y - distance\(name), u_pixel));
            """)
        }

        lines.append("""

            // Sight: the best any viewer perceives the point; darkvision raises the level by one step.
            litDim\(suffix) = max(litDim\(suffix), litBright\(suffix));
            float bright\(suffix) = 0.0;
            float dim\(suffix) = 0.0;
        """)

        for index in 0..<maxViewers {
            let name = "\(suffix)\(index)"
            lines.append("""
                float darkvision\(name) = step(0.5, u_viewer\(index).z)
                    * coverage(u_viewer\(index).z - distance\(name), u_pixel);
                bright\(suffix) = max(bright\(suffix),
                    sight\(name) * max(litBright\(suffix), darkvision\(name) * litDim\(suffix)));
                dim\(suffix) = max(dim\(suffix), sight\(name) * max(litDim\(suffix), darkvision\(name)));
            """)
        }

        lines.append("""
            dim\(suffix) = max(dim\(suffix), bright\(suffix));
        """)

        return lines.joined(separator: "\n")
    }

    /// GLSL source of the shader that renders a map.
    static let mapSource: String = """
    \(functions)

    float luma(vec3 color) {
        return dot(color, vec3(0.299, 0.587, 0.114));
    }

    void main() {
        vec4 map = texture2D(u_texture, v_tex_coord);

    \(perceptionStatements(uv: "v_tex_coord"))

        // Unseen: outlines where previously revealed, otherwise black.
        vec3 unseen = vec3(0.0);
        if (dim < 1.0) {
            // The outline is Sobel edge detection on the map.
            float tl = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(-1.0, 1.0)).rgb);
            float tc = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(0.0, 1.0)).rgb);
            float tr = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(1.0, 1.0)).rgb);
            float ml = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(-1.0, 0.0)).rgb);
            float mr = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(1.0, 0.0)).rgb);
            float bl = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(-1.0, -1.0)).rgb);
            float bc = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(0.0, -1.0)).rgb);
            float br = luma(texture2D(u_texture, v_tex_coord + u_texel * vec2(1.0, -1.0)).rgb);
            float gx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl);
            float gy = (tl + 2.0 * tc + tr) - (bl + 2.0 * bc + br);
            float edge = smoothstep(0.15, 0.5, length(vec2(gx, gy)));

            // Interpolated fog is 0.5 along the edge of a revealed texel, but up to 0.75 just inside an unrevealed
            // texel that has three revealed neighbors, so the threshold starts there to keep outlines within
            // revealed texels.
            float fog = smoothstep(0.75, 0.95, texture2D(u_fog, v_tex_coord).r);
            unseen = vec3(fog * edge) * map.a;
        }

        // Bright light is full color, dim light is greyscale; the coverage of each makes up the pixel.
        vec3 color = unseen * (1.0 - dim) + vec3(luma(map.rgb)) * (dim - bright) + map.rgb * bright;
        gl_FragColor = vec4(color, map.a);
    }
    """

    /// GLSL source of the shader that accumulates fog of war.
    ///
    /// Draws white where the map is currently seen, to be blended additively over the previous fog of war. The fog
    /// texture can be coarser than the screen, so to keep the revealed area inside the vision a fragment is only
    /// revealed when four points around it, `u_fog_texel` apart, are all seen.
    static let fogSource: String = """
    \(functions)

    void main() {
    \(perceptionStatements(uv: "v_tex_coord + u_fog_texel * vec2(-0.5, -0.5)", suffix: "A"))

    \(perceptionStatements(uv: "v_tex_coord + u_fog_texel * vec2(0.5, -0.5)", suffix: "B"))

    \(perceptionStatements(uv: "v_tex_coord + u_fog_texel * vec2(-0.5, 0.5)", suffix: "C"))

    \(perceptionStatements(uv: "v_tex_coord + u_fog_texel * vec2(0.5, 0.5)", suffix: "D"))

        float revealed = step(0.5, min(min(dimA, dimB), min(dimC, dimD)));
        gl_FragColor = vec4(revealed);
    }
    """
}
