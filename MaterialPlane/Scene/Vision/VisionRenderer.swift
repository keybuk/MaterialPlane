//
//  VisionRenderer.swift
//  MaterialPlane
//
//  Created by Claude on 11/27/26.
//

import CoreGraphics
import Foundation
import Metal

/// Renders what the viewers of a map can see, and accumulates its fog of war, into Metal textures covering the map.
///
/// The textures have a fixed size and are in the space of the map, not of any view, so they only need rendering when
/// a viewer, light, or wall changes, and can be shared by every view showing the map. The first row of each texture
/// is the top of the map.
///
/// Rendering has three passes, see `VisionShaders.metal` for how each is drawn:
/// 1. Illumination: the ambient light level, raised by lit areas, then by the light each viewer carries wherever
///    walls don't block it.
/// 2. Sight: for each viewer, the illumination wherever walls don't block its line of sight, raised within the
///    radius of its darkvision.
/// 3. Fog of war: the sight added to everything seen before.
///
/// This follows the same rules as `Vision`, which remains the reference the renderer is tested against.
@MainActor
final class VisionRenderer {
    enum Failure: Error {
        /// A Metal object couldn't be created.
        case unavailable(String)
    }

    /// Where a map is in the scene.
    struct Geometry: Equatable {
        /// Scene position of the map's bottom-left corner.
        var origin: CGPoint

        /// Scene vector along the map's bottom edge.
        var axisU: CGVector

        /// Scene vector along the map's left edge.
        var axisV: CGVector
    }

    /// Must match `VisionUniforms` in `VisionShaders.metal`.
    struct Uniforms {
        var clipX = SIMD4<Float>.zero
        var clipY = SIMD4<Float>.zero
        var originAxisU = SIMD4<Float>.zero
        var axisVPixel = SIMD4<Float>.zero
        var viewer = SIMD4<Float>.zero
        var color = SIMD4<Float>.zero
        var rect = SIMD4<Float>.zero
    }

    /// Number of samples per pixel, which antialiases the edges of shadows.
    static let sampleCount = 4

    let device: MTLDevice

    /// Width of the textures, in pixels.
    let width: Int

    /// Height of the textures, in pixels.
    let height: Int

    /// Light reaching each point of the map: red is the coverage in bright light, green in at least dim light.
    let illuminationTexture: MTLTexture

    /// What the viewers perceive of each point of the map: red is the coverage perceived in bright light, green in
    /// at least dim light.
    let sightTexture: MTLTexture

    /// Fog of war: the greatest coverage at which each point of the map has ever been perceived.
    let fogTexture: MTLTexture

    private let commandQueue: MTLCommandQueue

    private let illuminationSamples: MTLTexture
    private let sightSamples: MTLTexture
    private let stencilSamples: MTLTexture

    private let shadowPipeline: MTLRenderPipelineState
    private let areaPipeline: MTLRenderPipelineState
    private let lightPipeline: MTLRenderPipelineState
    private let sightPipeline: MTLRenderPipelineState
    private let fogPipeline: MTLRenderPipelineState

    /// Writes the stencil reference wherever drawn.
    private let shadowStencil: MTLDepthStencilState

    /// Passes wherever the stencil isn't the reference.
    private let unshadowedStencil: MTLDepthStencilState

    /// Ignores the stencil.
    private let ignoredStencil: MTLDepthStencilState

    /// Buffer holding ``bufferedWalls``.
    private var wallBuffer: MTLBuffer?
    private var bufferedWalls: [Wall] = []

    /// Whether the fog of war has been rendered to, and so has contents to keep.
    private var hasFog = false

    init(device: MTLDevice, width: Int, height: Int) throws {
        self.device = device
        self.width = width
        self.height = height

        guard let commandQueue = device.makeCommandQueue() else { throw Failure.unavailable("command queue") }
        self.commandQueue = commandQueue

        func makeTexture(_ name: String, format: MTLPixelFormat, sampleCount: Int = 1) throws -> MTLTexture {
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format,
                                                                      width: width,
                                                                      height: height,
                                                                      mipmapped: false)
            descriptor.storageMode = .private
            if sampleCount > 1 {
                descriptor.textureType = .type2DMultisample
                descriptor.sampleCount = sampleCount
                descriptor.usage = .renderTarget
            } else {
                descriptor.usage = [.renderTarget, .shaderRead]
            }

            guard let texture = device.makeTexture(descriptor: descriptor) else { throw Failure.unavailable(name) }
            texture.label = name
            return texture
        }

        illuminationTexture = try makeTexture("Illumination", format: .rg8Unorm)
        illuminationSamples = try makeTexture("Illumination Samples", format: .rg8Unorm, sampleCount: Self.sampleCount)
        sightTexture = try makeTexture("Sight", format: .rg8Unorm)
        sightSamples = try makeTexture("Sight Samples", format: .rg8Unorm, sampleCount: Self.sampleCount)
        stencilSamples = try makeTexture("Shadow Stencil", format: .stencil8, sampleCount: Self.sampleCount)
        fogTexture = try makeTexture("Fog of War", format: .r8Unorm)

        let library = try device.makeDefaultLibrary(bundle: Bundle(for: VisionRenderer.self))

        /// - Parameters:
        ///   - writesColor: `false` to only write the stencil.
        ///   - isMultisampled: `true` for the illumination and sight passes, which also have a stencil.
        func makePipeline(_ name: String,
                          vertex: String,
                          fragment: String,
                          format: MTLPixelFormat = .rg8Unorm,
                          writesColor: Bool = true,
                          isMultisampled: Bool = true)
            throws -> MTLRenderPipelineState
        {
            guard let vertexFunction = library.makeFunction(name: vertex) else { throw Failure.unavailable(vertex) }
            guard let fragmentFunction = library.makeFunction(name: fragment) else {
                throw Failure.unavailable(fragment)
            }

            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.label = name
            descriptor.vertexFunction = vertexFunction
            descriptor.fragmentFunction = fragmentFunction
            if isMultisampled {
                descriptor.rasterSampleCount = Self.sampleCount
                descriptor.stencilAttachmentPixelFormat = .stencil8
            }

            // Everything drawn is a coverage, and the result is the greatest of them.
            guard let attachment = descriptor.colorAttachments[0] else { throw Failure.unavailable(name) }
            attachment.pixelFormat = format
            attachment.writeMask = writesColor ? .all : []
            attachment.isBlendingEnabled = true
            attachment.rgbBlendOperation = .max
            attachment.alphaBlendOperation = .max
            attachment.sourceRGBBlendFactor = .one
            attachment.sourceAlphaBlendFactor = .one
            attachment.destinationRGBBlendFactor = .one
            attachment.destinationAlphaBlendFactor = .one

            return try device.makeRenderPipelineState(descriptor: descriptor)
        }

        shadowPipeline = try makePipeline("Shadows",
                                          vertex: "visionShadowVertex",
                                          fragment: "visionStencilFragment",
                                          writesColor: false)
        areaPipeline = try makePipeline("Lit Area", vertex: "visionRectVertex", fragment: "visionFlatFragment")
        lightPipeline = try makePipeline("Light", vertex: "visionMapVertex", fragment: "visionLightFragment")
        sightPipeline = try makePipeline("Sight", vertex: "visionMapVertex", fragment: "visionSightFragment")
        fogPipeline = try makePipeline("Fog of War",
                                       vertex: "visionMapVertex",
                                       fragment: "visionFogFragment",
                                       format: .r8Unorm,
                                       isMultisampled: false)

        func makeStencil(_ name: String, configure: (MTLStencilDescriptor) -> Void = { _ in }) throws
            -> MTLDepthStencilState
        {
            let descriptor = MTLDepthStencilDescriptor()
            descriptor.label = name

            let stencil = MTLStencilDescriptor()
            configure(stencil)
            descriptor.frontFaceStencil = stencil
            descriptor.backFaceStencil = stencil

            guard let state = device.makeDepthStencilState(descriptor: descriptor) else {
                throw Failure.unavailable(name)
            }
            return state
        }

        shadowStencil = try makeStencil("Shadow") { $0.depthStencilPassOperation = .replace }
        unshadowedStencil = try makeStencil("Unshadowed") { $0.stencilCompareFunction = .notEqual }
        ignoredStencil = try makeStencil("Ignored")
    }

    /// Discards the fog of war.
    func resetFog() {
        hasFog = false
    }

    /// Renders what the viewers can currently see, and adds it to the fog of war.
    ///
    /// Returns once rendering has completed.
    ///
    /// - Parameters:
    ///   - ambient: Light level outside any lit area.
    ///   - room: Area with its own light level.
    ///   - viewers: Viewers, at most 255.
    ///   - walls: Walls that block light and line of sight.
    ///   - geometry: Where the map is in the scene.
    func render(ambient: LightLevel, room: LitArea, viewers: [Viewer], walls: [Wall], geometry: Geometry) throws {
        precondition(viewers.count <= 255, "Each viewer needs its own stencil reference")

        guard let commandBuffer = commandQueue.makeCommandBuffer() else {
            throw Failure.unavailable("command buffer")
        }
        commandBuffer.label = "Vision"

        let wallBuffer = try buffer(for: walls)
        var uniforms = makeUniforms(for: geometry)

        func setUniforms(on encoder: MTLRenderCommandEncoder) {
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        }

        /// Draws the shadows of the walls from `uniforms.viewer` into the stencil as `reference`, then leaves the
        /// encoder set to draw only where that viewer is unshadowed.
        func drawShadows(on encoder: MTLRenderCommandEncoder, reference: Int) {
            encoder.setStencilReferenceValue(UInt32(reference))
            setUniforms(on: encoder)

            if let wallBuffer {
                encoder.setRenderPipelineState(shadowPipeline)
                encoder.setDepthStencilState(shadowStencil)
                encoder.setVertexBuffer(wallBuffer, offset: 0, index: 0)
                encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: walls.count)
            }

            encoder.setDepthStencilState(unshadowedStencil)
        }

        func makeEncoder(_ name: String,
                         samples: MTLTexture,
                         resolve: MTLTexture,
                         clearColor: MTLClearColor)
            throws -> MTLRenderCommandEncoder
        {
            let descriptor = MTLRenderPassDescriptor()
            guard let color = descriptor.colorAttachments[0],
                  let stencil = descriptor.stencilAttachment else { throw Failure.unavailable(name) }
            color.texture = samples
            color.resolveTexture = resolve
            color.loadAction = .clear
            color.clearColor = clearColor
            color.storeAction = .multisampleResolve

            stencil.texture = stencilSamples
            stencil.loadAction = .clear
            stencil.clearStencil = 0
            stencil.storeAction = .dontCare

            guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor) else {
                throw Failure.unavailable(name)
            }
            encoder.label = name
            return encoder
        }

        // Illumination: the ambient level, the lit area, then the light carried by each viewer.
        let ambientColor = Self.color(for: ambient)
        let illumination = try makeEncoder("Illumination",
                                           samples: illuminationSamples,
                                           resolve: illuminationTexture,
                                           clearColor: MTLClearColor(red: Double(ambientColor.x),
                                                                     green: Double(ambientColor.y),
                                                                     blue: 0,
                                                                     alpha: 1))

        uniforms.color = Self.color(for: room.level)
        uniforms.rect = SIMD4(Float(room.rect.minX), Float(room.rect.minY),
                              Float(room.rect.maxX), Float(room.rect.maxY))
        illumination.setRenderPipelineState(areaPipeline)
        illumination.setDepthStencilState(ignoredStencil)
        setUniforms(on: illumination)
        illumination.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)

        for (index, viewer) in viewers.enumerated() where viewer.brightLightRadius > 0 || viewer.dimLightRadius > 0 {
            uniforms.viewer = SIMD4(Float(viewer.position.x), Float(viewer.position.y),
                                    Float(viewer.brightLightRadius), Float(viewer.dimLightRadius))
            drawShadows(on: illumination, reference: index + 1)

            illumination.setRenderPipelineState(lightPipeline)
            illumination.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        }
        illumination.endEncoding()

        // Sight: what each viewer perceives of the illumination.
        let sight = try makeEncoder("Sight",
                                    samples: sightSamples,
                                    resolve: sightTexture,
                                    clearColor: MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1))
        sight.setFragmentTexture(illuminationTexture, index: 0)

        for (index, viewer) in viewers.enumerated() {
            uniforms.viewer = SIMD4(Float(viewer.position.x), Float(viewer.position.y),
                                    Float(viewer.darkvisionRadius), 0)
            drawShadows(on: sight, reference: index + 1)

            sight.setRenderPipelineState(sightPipeline)
            sight.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        }
        sight.endEncoding()

        // Fog of war: the sight added to everything seen before.
        let fogDescriptor = MTLRenderPassDescriptor()
        guard let fogColor = fogDescriptor.colorAttachments[0] else { throw Failure.unavailable("Fog of War") }
        fogColor.texture = fogTexture
        fogColor.loadAction = hasFog ? .load : .clear
        fogColor.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        fogColor.storeAction = .store

        guard let fog = commandBuffer.makeRenderCommandEncoder(descriptor: fogDescriptor) else {
            throw Failure.unavailable("Fog of War")
        }
        fog.label = "Fog of War"
        fog.setRenderPipelineState(fogPipeline)
        fog.setFragmentTexture(sightTexture, index: 0)
        setUniforms(on: fog)
        fog.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        fog.endEncoding()

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        if let error = commandBuffer.error {
            throw error
        }

        hasFog = true
    }

    /// Returns the contents of a texture, first row first.
    ///
    /// This copies the texture back from the GPU, so is for saving and testing, not for use every frame.
    func pixels(of texture: MTLTexture) throws -> [UInt8] {
        let bytesPerPixel = switch texture.pixelFormat {
        case .r8Unorm: 1
        case .rg8Unorm: 2
        case .rgba8Unorm, .bgra8Unorm: 4
        default: preconditionFailure("Unsupported pixel format")
        }
        let bytesPerRow = texture.width * bytesPerPixel
        let length = bytesPerRow * texture.height

        guard let buffer = device.makeBuffer(length: length, options: .storageModeShared),
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeBlitCommandEncoder()
        else {
            throw Failure.unavailable("read back")
        }

        encoder.copy(from: texture,
                     sourceSlice: 0,
                     sourceLevel: 0,
                     sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                     sourceSize: MTLSize(width: texture.width, height: texture.height, depth: 1),
                     to: buffer,
                     destinationOffset: 0,
                     destinationBytesPerRow: bytesPerRow,
                     destinationBytesPerImage: length)
        encoder.endEncoding()

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        if let error = commandBuffer.error {
            throw error
        }

        return Array(UnsafeBufferPointer(start: buffer.contents().assumingMemoryBound(to: UInt8.self), count: length))
    }

    /// Returns the color holding a light level as coverage: red for bright, green for at least dim.
    private static func color(for level: LightLevel) -> SIMD4<Float> {
        switch level {
        case .darkness: SIMD4(0, 0, 0, 1)
        case .dim: SIMD4(0, 1, 0, 1)
        case .bright: SIMD4(1, 1, 0, 1)
        }
    }

    /// Returns the uniforms that depend only on where the map is.
    private func makeUniforms(for geometry: Geometry) -> Uniforms {
        let origin = geometry.origin, axisU = geometry.axisU, axisV = geometry.axisV

        // A scene position p is at texture coordinate (u, v) where p = origin + u·axisU + v·axisV, and clip space
        // runs from -1 to 1 across the map. Solving for u and v gives each clip coordinate as a row to multiply
        // by (x, y, w); for a direction w is 0, which leaves out the translation.
        let determinant = axisU.dx * axisV.dy - axisU.dy * axisV.dx
        let clipX = SIMD4(Float(2 * axisV.dy / determinant),
                          Float(-2 * axisV.dx / determinant),
                          Float(2 * (axisV.dx * origin.y - axisV.dy * origin.x) / determinant - 1),
                          0)
        let clipY = SIMD4(Float(-2 * axisU.dy / determinant),
                          Float(2 * axisU.dx / determinant),
                          Float(2 * (axisU.dy * origin.x - axisU.dx * origin.y) / determinant - 1),
                          0)

        var uniforms = Uniforms()
        uniforms.clipX = clipX
        uniforms.clipY = clipY
        uniforms.originAxisU = SIMD4(Float(origin.x), Float(origin.y), Float(axisU.dx), Float(axisU.dy))
        uniforms.axisVPixel = SIMD4(Float(axisV.dx), Float(axisV.dy),
                                    Float(hypot(axisU.dx, axisU.dy) / CGFloat(width)), 0)
        return uniforms
    }

    /// Returns a buffer holding the ends of each wall, or `nil` if there are none.
    private func buffer(for walls: [Wall]) throws -> MTLBuffer? {
        guard !walls.isEmpty else { return nil }
        if let wallBuffer, walls == bufferedWalls {
            return wallBuffer
        }

        let ends = walls.map {
            SIMD4(Float($0.start.x), Float($0.start.y), Float($0.end.x), Float($0.end.y))
        }
        guard let buffer = device.makeBuffer(bytes: ends,
                                             length: MemoryLayout<SIMD4<Float>>.stride * ends.count,
                                             options: .storageModeShared)
        else {
            throw Failure.unavailable("wall buffer")
        }
        buffer.label = "Walls"

        wallBuffer = buffer
        bufferedWalls = walls
        return buffer
    }
}
