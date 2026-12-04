//
//  MapCompositor.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

import AppKit
import CoreGraphics
import Foundation
import Metal

/// Draws maps and grids into a view with Metal.
///
/// A map is drawn according to what is seen of it: in full color where perceived in bright light, in greyscale where
/// perceived in dim light, and as outlines where it has been perceived before; from the textures a `VisionRenderer`
/// produces for the map. This is all that needs drawing each frame, and is all that depends on the view.
///
/// A grid is computed for each pixel, so needs no geometry, and is unaffected by vision.
@MainActor
final class MapCompositor {
    /// How a view looks at the scene, in the terms of a SpriteKit scene and its camera node.
    struct Camera: Equatable {
        /// Size of the scene, which fills the view.
        var sceneSize: CGSize

        /// Position of the camera in the scene, which is drawn at the center of the view.
        var position = CGPoint.zero

        /// Scale of the camera: the number of scene points covered by each point of the view.
        var scale = CGSize(width: 1, height: 1)

        /// Rotation of the camera, in radians.
        var rotation: CGFloat = 0

        /// Rows of the transform from homogeneous scene coordinates (x, y, w) to clip space.
        var clipRows: (x: SIMD4<Float>, y: SIMD4<Float>) {
            // A camera node places its own coordinates in the scene by scaling, then rotating, then moving to its
            // position; the view shows those coordinates with its center at the origin. So going the other way a
            // scene position is moved, rotated back, and scaled down, then divided by half the size of the scene to
            // run from -1 to 1 across the view.
            let cosine = cos(rotation), sine = sin(rotation)
            let scaleX = scale.width * sceneSize.width / 2
            let scaleY = scale.height * sceneSize.height / 2

            return (x: SIMD4(Float(cosine / scaleX),
                             Float(sine / scaleX),
                             Float(-(cosine * position.x + sine * position.y) / scaleX),
                             0),
                    y: SIMD4(Float(-sine / scaleY),
                             Float(cosine / scaleY),
                             Float((sine * position.x - cosine * position.y) / scaleY),
                             0))
        }
    }

    /// How a grid is drawn.
    ///
    /// This follows the rules of `GridNode`: lines are two points wide, growing with the map when zoomed in; and
    /// when zoomed out, lines are drawn at a power of two multiple of the grid size, with fainter lines halfway
    /// between.
    struct Grid: Equatable {
        /// Smallest distance between lines, in points of the view, at which a grid is drawn.
        static let minimumSpacing: CGFloat = 25

        /// Distance between lines, in the scene.
        var spacing: CGSize

        /// Width of the lines, in pixels.
        var lineWidth: CGFloat

        /// Number of divisions between lines at which fainter lines are drawn, or zero for none.
        var divisions = 0

        /// Width of the fainter lines, in pixels.
        var divisionLineWidth: CGFloat = 1

        /// Color of the lines.
        var color: NSColor

        init(spacing: CGSize,
             lineWidth: CGFloat,
             divisions: Int = 0,
             divisionLineWidth: CGFloat = 1,
             color: NSColor)
        {
            self.spacing = spacing
            self.lineWidth = lineWidth
            self.divisions = divisions
            self.divisionLineWidth = divisionLineWidth
            self.color = color
        }

        /// Returns how the grid of a dungeon is drawn by a camera, or `nil` if its lines would be too close together.
        /// - Parameters:
        ///   - gridSize: Size of a grid square, in the scene.
        ///   - cameraScale: Scale of the camera.
        ///   - pixelsPerPoint: Number of pixels to a point of the view.
        ///   - color: Color of the lines.
        init?(gridSize: CGSize, cameraScale: CGSize, pixelsPerPoint: CGFloat, color: NSColor) {
            let scale = max(cameraScale.width, cameraScale.height)

            // When zoomed out, the number of grid squares between lines doubles each time the scale does.
            let multiple = exp2(ceil(log2(max(1, ceil(scale)))))
            let spacing = CGSize(width: gridSize.width * multiple, height: gridSize.height * multiple)
            guard min(abs(spacing.width / cameraScale.width), abs(spacing.height / cameraScale.height))
                >= Self.minimumSpacing else { return nil }

            self.init(spacing: spacing,
                      lineWidth: 2 * max(1, 1 / scale) * pixelsPerPoint,
                      divisions: multiple > 1 ? 2 : 0,
                      divisionLineWidth: pixelsPerPoint,
                      color: color)
        }
    }

    let device: MTLDevice

    private let pipeline: MTLRenderPipelineState
    private let gridPipeline: MTLRenderPipelineState

    /// - Parameters:
    ///   - device: Device to draw with.
    ///   - pixelFormat: Pixel format of the color attachment that will be drawn to.
    init(device: MTLDevice, pixelFormat: MTLPixelFormat) throws {
        self.device = device

        let library = try device.makeDefaultLibrary(bundle: Bundle(for: MapCompositor.self))

        func makePipeline(_ name: String, fragment: String) throws -> MTLRenderPipelineState {
            guard let vertexFunction = library.makeFunction(name: "mapCompositeVertex"),
                  let fragmentFunction = library.makeFunction(name: fragment)
            else {
                throw VisionRenderer.Failure.unavailable(fragment)
            }

            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.label = name
            descriptor.vertexFunction = vertexFunction
            descriptor.fragmentFunction = fragmentFunction

            // Colors are premultiplied by their alpha.
            guard let attachment = descriptor.colorAttachments[0] else {
                throw VisionRenderer.Failure.unavailable(name)
            }
            attachment.pixelFormat = pixelFormat
            attachment.isBlendingEnabled = true
            attachment.sourceRGBBlendFactor = .one
            attachment.sourceAlphaBlendFactor = .one
            attachment.destinationRGBBlendFactor = .oneMinusSourceAlpha
            attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha

            return try device.makeRenderPipelineState(descriptor: descriptor)
        }

        pipeline = try makePipeline("Map", fragment: "mapCompositeFragment")
        gridPipeline = try makePipeline("Grid", fragment: "gridFragment")
    }

    /// Draws a map.
    ///
    /// The render pass being encoded must have a single-sampled color attachment of the pixel format the compositor
    /// was created with, and no depth or stencil attachment.
    ///
    /// - Parameters:
    ///   - map: Image of the map, premultiplied by its alpha; the first row is the top of the map.
    ///   - sight: What the viewers perceive of the map, see `VisionRenderer.sightTexture`.
    ///   - fog: Fog of war of the map, see `VisionRenderer.fogTexture`.
    ///   - geometry: Where the map is in the scene.
    ///   - camera: How the view looks at the scene.
    ///   - encoder: Encoder of the render pass to draw in.
    func draw(map: MTLTexture,
              sight: MTLTexture,
              fog: MTLTexture,
              geometry: VisionRenderer.Geometry,
              camera: Camera,
              on encoder: MTLRenderCommandEncoder)
    {
        var uniforms = VisionRenderer.Uniforms()
        (uniforms.clipX, uniforms.clipY) = camera.clipRows
        uniforms.originAxisU = SIMD4(Float(geometry.origin.x), Float(geometry.origin.y),
                                     Float(geometry.axisU.dx), Float(geometry.axisU.dy))
        uniforms.axisVPixel = SIMD4(Float(geometry.axisV.dx), Float(geometry.axisV.dy), 0, 0)
        uniforms.rect = SIMD4(1 / Float(map.width), 1 / Float(map.height), 0, 0)

        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<VisionRenderer.Uniforms>.stride, index: 1)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<VisionRenderer.Uniforms>.stride, index: 1)
        encoder.setFragmentTexture(map, index: 0)
        encoder.setFragmentTexture(sight, index: 1)
        encoder.setFragmentTexture(fog, index: 2)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }

    /// Draws a grid over an area of the scene.
    ///
    /// Lines are at multiples of the spacing from the origin of the scene, wherever the area is. The render pass
    /// being encoded must be as for ``draw(map:sight:fog:geometry:camera:on:)``.
    ///
    /// - Parameters:
    ///   - grid: How the grid is drawn.
    ///   - area: Area of the scene to cover, such as that of a map.
    ///   - camera: How the view looks at the scene.
    ///   - pixelsPerPoint: Number of pixels to a point of the view.
    ///   - encoder: Encoder of the render pass to draw in.
    func draw(grid: Grid,
              over area: VisionRenderer.Geometry,
              camera: Camera,
              pixelsPerPoint: CGFloat,
              on encoder: MTLRenderCommandEncoder)
    {
        var uniforms = VisionRenderer.Uniforms()
        (uniforms.clipX, uniforms.clipY) = camera.clipRows
        uniforms.originAxisU = SIMD4(Float(area.origin.x), Float(area.origin.y),
                                     Float(area.axisU.dx), Float(area.axisU.dy))
        uniforms.axisVPixel = SIMD4(Float(area.axisV.dx), Float(area.axisV.dy), 0, 0)

        // Lines can only be aligned to pixels while they run along them.
        let snaps = abs(camera.rotation) < 1e-6
        uniforms.viewer = SIMD4(Float(grid.spacing.width), Float(grid.spacing.height),
                                Float(grid.lineWidth), snaps ? 1 : 0)
        uniforms.rect = SIMD4(Float(grid.divisions), Float(grid.divisionLineWidth),
                              Float(camera.scale.width / pixelsPerPoint),
                              Float(camera.scale.height / pixelsPerPoint))

        let color = grid.color.usingColorSpace(.sRGB) ?? .white
        let alpha = Float(color.alphaComponent)
        uniforms.color = SIMD4(Float(color.redComponent) * alpha,
                               Float(color.greenComponent) * alpha,
                               Float(color.blueComponent) * alpha,
                               alpha)

        encoder.setRenderPipelineState(gridPipeline)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<VisionRenderer.Uniforms>.stride, index: 1)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<VisionRenderer.Uniforms>.stride, index: 1)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }
}
