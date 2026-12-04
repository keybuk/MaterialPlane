//
//  VisionShaders.metal
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

#include <metal_stdlib>

using namespace metal;

// Shaders for VisionRenderer, which renders what the viewers of a map can see into textures covering the map.
//
// Light and sight are both blocked by walls. Rather than looking walls up, the shadow each wall casts is drawn as
// geometry into the stencil buffer: a quad from the wall away from the viewer to infinity. Anything then drawn for
// that viewer is tested against the stencil, so the edges of shadows are exact and are antialiased by multisampling.
//
// Colors hold coverage: red is the coverage in bright light, green the coverage in at least dim light.

// Must match VisionRenderer.Uniforms.
struct VisionUniforms {
    // Rows of the transform from homogeneous scene coordinates (x, y, w) to clip space.
    float4 clipX;
    float4 clipY;

    // Scene position of the bottom-left of the map (xy) and the scene vector along its bottom edge (zw).
    float4 originAxisU;

    // Scene vector along the left edge of the map (xy), and the size of a pixel of the target in the scene (z).
    float4 axisVPixel;

    // Position of the viewer (xy) and two radii (zw): of bright and dim light, or of darkvision.
    float4 viewer;

    // Color drawn by visionFlatFragment.
    float4 color;

    // Rectangle in the scene drawn by visionRectVertex, as minimum (xy) and maximum (zw).
    float4 rect;
};

struct VisionShadowVertex {
    float4 position [[position]];
};

struct VisionVertex {
    float4 position [[position]];

    // Position in the scene.
    float2 scene;

    // Texture coordinate within a texture covering the map.
    float2 uv;
};

static float4 visionClip(VisionUniforms uniforms, float2 point, float w) {
    float3 homogeneous = float3(point, w);
    return float4(dot(uniforms.clipX.xyz, homogeneous), dot(uniforms.clipY.xyz, homogeneous), 0.0, w);
}

// Returns the coverage of a pixel that is `inside` an edge by a signed distance.
static float visionCoverage(float inside, float pixel) {
    return saturate(inside / pixel + 0.5);
}

// Draws the shadow cast by a wall, as a triangle strip of four vertices per instance. The first two vertices are
// the ends of the wall; the last two are the same ends projected away from the viewer to infinity, which a w of
// zero expresses exactly.
vertex VisionShadowVertex visionShadowVertex(uint vertexID [[vertex_id]],
                                             uint instanceID [[instance_id]],
                                             const device float4 *walls [[buffer(0)]],
                                             constant VisionUniforms &uniforms [[buffer(1)]]) {
    float4 wall = walls[instanceID];
    float2 end = (vertexID & 1) ? wall.zw : wall.xy;

    VisionShadowVertex out;
    if (vertexID >= 2) {
        out.position = visionClip(uniforms, end - uniforms.viewer.xy, 0.0);
    } else {
        out.position = visionClip(uniforms, end, 1.0);
    }
    return out;
}

// Draws a quad covering the whole map, as a triangle strip of four vertices.
vertex VisionVertex visionMapVertex(uint vertexID [[vertex_id]],
                                    constant VisionUniforms &uniforms [[buffer(1)]]) {
    float2 unit = float2(float(vertexID & 1), float(vertexID >> 1));

    VisionVertex out;
    out.position = float4(unit * 2.0 - 1.0, 0.0, 1.0);
    out.scene = uniforms.originAxisU.xy + unit.x * uniforms.originAxisU.zw + unit.y * uniforms.axisVPixel.xy;
    // The first row of a texture is the top of the map.
    out.uv = float2(unit.x, 1.0 - unit.y);
    return out;
}

// Draws a rectangle in the scene, as a triangle strip of four vertices.
vertex VisionVertex visionRectVertex(uint vertexID [[vertex_id]],
                                     constant VisionUniforms &uniforms [[buffer(1)]]) {
    float2 corner = float2((vertexID & 1) ? uniforms.rect.z : uniforms.rect.x,
                           (vertexID >> 1) ? uniforms.rect.w : uniforms.rect.y);

    VisionVertex out;
    out.position = visionClip(uniforms, corner, 1.0);
    out.scene = corner;
    out.uv = float2(0.0);
    return out;
}

// Used when only the stencil is written.
fragment float4 visionStencilFragment() {
    return float4(0.0);
}

// Draws a flat color, for the base light level of an area.
fragment float4 visionFlatFragment(VisionVertex in [[stage_in]],
                                   constant VisionUniforms &uniforms [[buffer(1)]]) {
    return uniforms.color;
}

// Draws the light shed by a viewer: bright within the first radius, dim within the second.
fragment float4 visionLightFragment(VisionVertex in [[stage_in]],
                                    constant VisionUniforms &uniforms [[buffer(1)]]) {
    float pixel = uniforms.axisVPixel.z;
    float distance = length(in.scene - uniforms.viewer.xy);
    float bright = visionCoverage(uniforms.viewer.z - distance, pixel);
    float dim = max(bright, visionCoverage(uniforms.viewer.w - distance, pixel));
    return float4(bright, dim, 0.0, 1.0);
}

// Draws what a viewer perceives: the illumination, raised one level within the radius of its darkvision.
fragment float4 visionSightFragment(VisionVertex in [[stage_in]],
                                    constant VisionUniforms &uniforms [[buffer(1)]],
                                    texture2d<float> illumination [[texture(0)]]) {
    constexpr sampler nearestSampler(coord::normalized, filter::nearest, address::clamp_to_edge);

    float2 lit = illumination.sample(nearestSampler, in.uv).rg;

    float pixel = uniforms.axisVPixel.z;
    float distance = length(in.scene - uniforms.viewer.xy);
    float darkvision = uniforms.viewer.z > 0.0 ? visionCoverage(uniforms.viewer.z - distance, pixel) : 0.0;

    float bright = max(lit.r, darkvision * lit.g);
    float dim = max(max(lit.g, darkvision), bright);
    return float4(bright, dim, 0.0, 1.0);
}

// Draws what is currently seen, to be accumulated into the fog of war.
fragment float4 visionFogFragment(VisionVertex in [[stage_in]],
                                  texture2d<float> sight [[texture(0)]]) {
    constexpr sampler nearestSampler(coord::normalized, filter::nearest, address::clamp_to_edge);

    return float4(sight.sample(nearestSampler, in.uv).g);
}

// MARK: - Map

// Shaders for MapCompositor, which draws a map into a view according to what is seen of it.
//
// These use the same uniforms: the clip transform is that of the view's camera, and `rect.xy` is the size of a texel
// of the map in texture coordinates.

// Draws the map where it is in the scene, as a triangle strip of four vertices.
vertex VisionVertex mapCompositeVertex(uint vertexID [[vertex_id]],
                                       constant VisionUniforms &uniforms [[buffer(1)]]) {
    float2 unit = float2(float(vertexID & 1), float(vertexID >> 1));

    VisionVertex out;
    out.scene = uniforms.originAxisU.xy + unit.x * uniforms.originAxisU.zw + unit.y * uniforms.axisVPixel.xy;
    out.position = visionClip(uniforms, out.scene, 1.0);
    out.uv = float2(unit.x, 1.0 - unit.y);
    return out;
}

static float mapLuma(float3 color) {
    return dot(color, float3(0.299, 0.587, 0.114));
}

// Draws the map in full color where perceived in bright light, in greyscale where perceived in dim light, and as
// outlines where it isn't perceived now but has been before.
fragment float4 mapCompositeFragment(VisionVertex in [[stage_in]],
                                     constant VisionUniforms &uniforms [[buffer(1)]],
                                     texture2d<float> map [[texture(0)]],
                                     texture2d<float> sight [[texture(1)]],
                                     texture2d<float> fog [[texture(2)]]) {
    constexpr sampler linearSampler(coord::normalized, filter::linear, address::clamp_to_edge);

    // The map has mipmaps, so that it doesn't shimmer when zoomed out.
    constexpr sampler mapSampler(coord::normalized, filter::linear, mip_filter::linear, address::clamp_to_edge);

    float4 color = map.sample(mapSampler, in.uv);
    float2 seen = sight.sample(linearSampler, in.uv).rg;

    // The fog of war holds everything ever seen, including what is seen now, and is filtered identically to the
    // sight. The difference is exactly what is remembered but not seen, so no outline can show beside the vision.
    float remembered = max(fog.sample(linearSampler, in.uv).r - seen.g, 0.0);

    float3 outline = float3(0.0);
    if (remembered > 0.0) {
        // Sobel edge detection on the map.
        float2 texel = uniforms.rect.xy;
        float tl = mapLuma(map.sample(linearSampler, in.uv + texel * float2(-1.0, -1.0)).rgb);
        float tc = mapLuma(map.sample(linearSampler, in.uv + texel * float2(0.0, -1.0)).rgb);
        float tr = mapLuma(map.sample(linearSampler, in.uv + texel * float2(1.0, -1.0)).rgb);
        float ml = mapLuma(map.sample(linearSampler, in.uv + texel * float2(-1.0, 0.0)).rgb);
        float mr = mapLuma(map.sample(linearSampler, in.uv + texel * float2(1.0, 0.0)).rgb);
        float bl = mapLuma(map.sample(linearSampler, in.uv + texel * float2(-1.0, 1.0)).rgb);
        float bc = mapLuma(map.sample(linearSampler, in.uv + texel * float2(0.0, 1.0)).rgb);
        float br = mapLuma(map.sample(linearSampler, in.uv + texel * float2(1.0, 1.0)).rgb);
        float gx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl);
        float gy = (tl + 2.0 * tc + tr) - (bl + 2.0 * bc + br);
        outline = float3(smoothstep(0.15, 0.5, length(float2(gx, gy))));
    }

    // The coverage of each makes up the pixel; the map's color is premultiplied by its alpha.
    float3 result = color.rgb * seen.r + float3(mapLuma(color.rgb)) * (seen.g - seen.r) + outline * remembered * color.a;
    return float4(result, color.a);
}

// MARK: - Grid

// Shader for the grid drawn by MapCompositor, which uses mapCompositeVertex to cover an area of the scene.
//
// The grid is computed for each pixel from its position in the scene, so it needs no geometry, follows the camera
// and any rotation of what it covers, and is unaffected by vision. For this `viewer` holds the spacing of the lines
// in the scene (xy), their width in pixels (z), and whether to snap them to pixels (w); `rect` holds the number of
// divisions between lines to draw fainter lines at (x), the width of those in pixels (y), and the size of a pixel in
// the scene (zw).

// Returns the coverage of a pixel by the lines of a grid.
static float gridCoverage(float2 scene, float2 position, float2 spacing, float2 pixel, float width, bool snap) {
    // Signed distance in pixels to the nearest line on each axis.
    float2 nearest = round(scene / spacing) * spacing;
    float2 offset = (nearest - scene) / pixel;

    if (snap) {
        // With the camera unrotated lines run along rows and columns of pixels, so each is drawn a whole number of
        // pixels wide and aligned to them, to be crisp. Every pixel near a line computes the same center for it.
        float pixels = max(round(width), 1.0);
        float2 center = float2(position.x + offset.x, position.y - offset.y);
        float2 snapped = fmod(pixels, 2.0) > 0.5 ? floor(center) + 0.5 : round(center);
        float2 distance = abs(position - snapped);
        return min(distance.x, distance.y) < pixels * 0.5 ? 1.0 : 0.0;
    }

    // Otherwise lines are antialiased.
    float2 distance = abs(offset);
    return saturate(width * 0.5 - min(distance.x, distance.y) + 0.5);
}

fragment float4 gridFragment(VisionVertex in [[stage_in]],
                             constant VisionUniforms &uniforms [[buffer(1)]]) {
    float2 spacing = uniforms.viewer.xy;
    float2 pixel = uniforms.rect.zw;
    bool snap = uniforms.viewer.w > 0.5;

    float coverage = gridCoverage(in.scene, in.position.xy, spacing, pixel, uniforms.viewer.z, snap);
    if (uniforms.rect.x > 0.5) {
        // Fainter lines dividing the grid, shown when zoomed out.
        float divided = gridCoverage(in.scene, in.position.xy, spacing / uniforms.rect.x, pixel, uniforms.rect.y, snap);
        coverage = max(coverage, 0.5 * divided);
    }

    // The color is premultiplied by its alpha.
    return uniforms.color * coverage;
}
