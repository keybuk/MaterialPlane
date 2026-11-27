//
//  VisionTests.swift
//  MaterialPlaneTests
//
//  Created by Claude on 11/27/26.
//

import CoreGraphics
import Testing
@testable import MaterialPlane

struct ShadowMapTests {
    /// A wall due east of the origin, spanning directions 0.375 to 0.625.
    let eastWall = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))

    @Test
    func `turn(x:y:) starts due west and proceeds counter-clockwise`() {
        #expect(ShadowMap.turn(x: -1, y: 0) == 0)
        #expect(abs(ShadowMap.turn(x: 0, y: -1) - 0.25) < 1e-12)
        #expect(abs(ShadowMap.turn(x: 1, y: 0) - 0.5) < 1e-12)
        #expect(abs(ShadowMap.turn(x: 0, y: 1) - 0.75) < 1e-12)
    }

    @Test
    func `init with no walls has a single empty sector`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [], maxDistance: 100)

        #expect(shadowMap.sectors == [ShadowMap.Sector(start: 0, end: 1, line: nil)])
        #expect(shadowMap.depth(toward: CGPoint(x: 5, y: 3)) == 100)
    }

    @Test
    func `init divides the circle at wall endpoints`() throws {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)

        try #require(shadowMap.sectors.count == 3)
        #expect(shadowMap.sectors[0].start == 0)
        #expect(shadowMap.sectors[0].line == nil)
        #expect(abs(shadowMap.sectors[1].start - 0.375) < 1e-12)
        #expect(abs(shadowMap.sectors[1].end - 0.625) < 1e-12)
        #expect(shadowMap.sectors[2].end == 1)
        #expect(shadowMap.sectors[2].line == nil)

        let line = try #require(shadowMap.sectors[1].line)
        #expect(abs(line.normal - 0.5) < 1e-12)
        #expect(abs(line.distance - 10) < 1e-12)
    }

    @Test
    func `init ignores walls beyond maximum distance`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 5)

        #expect(shadowMap.sectors.allSatisfy { $0.line == nil })
    }

    @Test
    func `depth(toward:) is exact along a wall`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)

        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: 0)) - 10) < 1e-9)
        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: 25)) - hypot(10, 5)) < 1e-9)
        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: -49)) - hypot(10, 9.8)) < 1e-9)
        #expect(shadowMap.depth(toward: CGPoint(x: -50, y: 0)) == 100)
    }

    @Test
    func `depth(toward:) is relative to origin`() {
        let shadowMap = ShadowMap(origin: CGPoint(x: 4, y: 0), walls: [eastWall], maxDistance: 100)

        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: 0)) - 6) < 1e-9)
    }

    @Test
    func `depth(toward:) returns nearest of overlapping walls`() {
        let farWall = Wall(start: CGPoint(x: 20, y: -40), end: CGPoint(x: 20, y: 40))
        let shadowMap = ShadowMap(origin: .zero, walls: [farWall, eastWall], maxDistance: 100)

        // Behind the near wall, then past its end where only the far wall remains.
        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: 0)) - 10) < 1e-9)
        #expect(abs(shadowMap.depth(toward: CGPoint(x: 20, y: 30)) - hypot(20, 30)) < 1e-9)
    }

    @Test
    func `canSee(_:) is true in front of wall and false behind`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)

        #expect(shadowMap.canSee(CGPoint(x: 5, y: 0)))
        #expect(!shadowMap.canSee(CGPoint(x: 15, y: 0)))
        #expect(shadowMap.canSee(CGPoint(x: -15, y: 0)))
    }

    @Test
    func `canSee(_:) is exact at the end of a wall`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)

        // Either side of the ray through the end of the wall at (10, 10).
        #expect(!shadowMap.canSee(CGPoint(x: 20, y: 19.999)))
        #expect(shadowMap.canSee(CGPoint(x: 20, y: 20.001)))
    }

    @Test
    func `canSee(_:bias:) is true just behind wall`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)

        #expect(shadowMap.canSee(CGPoint(x: 11, y: 0), bias: 2))
        #expect(!shadowMap.canSee(CGPoint(x: 15, y: 0), bias: 2))
    }

    @Test
    func `canSee(_:) is false behind wall crossing direction zero`() {
        // A wall due west spans the direction at which the circle is split.
        let wall = Wall(start: CGPoint(x: -10, y: -10), end: CGPoint(x: -10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [wall], maxDistance: 100)

        #expect(!shadowMap.canSee(CGPoint(x: -15, y: 0.1)))
        #expect(!shadowMap.canSee(CGPoint(x: -15, y: -0.1)))
        #expect(!shadowMap.canSee(CGPoint(x: -15, y: 12)))
        #expect(shadowMap.canSee(CGPoint(x: -5, y: 0)))
    }

    @Test
    func `canSee(_:) is false through the corner where two walls meet`() {
        let northWall = Wall(start: CGPoint(x: 10, y: 10), end: CGPoint(x: -10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall, northWall], maxDistance: 100)

        #expect(!shadowMap.canSee(CGPoint(x: 20, y: 20)))
        #expect(!shadowMap.canSee(CGPoint(x: 20, y: 19.9)))
        #expect(!shadowMap.canSee(CGPoint(x: 19.9, y: 20)))
    }

    /// Returns the 24-bit fraction packed into a pixel.
    func unpack(_ pixels: [UInt8], resolution: Int, row: Int, bin: Int) -> CGFloat {
        let index = (row * resolution + bin) * 4
        let value = Int(pixels[index]) << 16 | Int(pixels[index + 1]) << 8 | Int(pixels[index + 2])
        return CGFloat(value) / 16_777_215
    }

    @Test
    func `packedPixels(resolution:) packs a line into both halves of a bin within a sector`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)
        let pixels = shadowMap.packedPixels(resolution: 16)

        #expect(pixels.count == ShadowMap.packedRows * 16 * 4)

        // Bin 7 covers directions 0.4375 to 0.5, entirely within the sector of the wall.
        for row in [0, 2] {
            #expect(abs(unpack(pixels, resolution: 16, row: row, bin: 7) - 0.5) < 1e-6)
        }
        for row in [1, 3] {
            #expect(abs(unpack(pixels, resolution: 16, row: row, bin: 7) - 0.1) < 1e-6)
        }
        #expect(abs(unpack(pixels, resolution: 16, row: 4, bin: 7) - 0.4375) < 1e-6)
    }

    @Test
    func `packedPixels(resolution:) packs no wall at maximum distance`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)
        let pixels = shadowMap.packedPixels(resolution: 8)

        // Bin 0 covers directions 0 to 0.125, where there is no wall.
        #expect(unpack(pixels, resolution: 8, row: 1, bin: 0) == 1)
        #expect(unpack(pixels, resolution: 8, row: 3, bin: 0) == 1)
    }

    @Test
    func `packedPixels(resolution:) splits a bin at a sector boundary`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)
        let pixels = shadowMap.packedPixels(resolution: 4)

        // Bin 1 covers directions 0.25 to 0.5; the wall begins part way through, at 0.375.
        #expect(unpack(pixels, resolution: 4, row: 1, bin: 1) == 1)
        #expect(abs(unpack(pixels, resolution: 4, row: 2, bin: 1) - 0.5) < 1e-6)
        #expect(abs(unpack(pixels, resolution: 4, row: 3, bin: 1) - 0.1) < 1e-6)
        #expect(abs(unpack(pixels, resolution: 4, row: 4, bin: 1) - 0.375) < 1e-6)
    }

    @Test
    func `packedPixels(resolution:) leaves alpha opaque`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [eastWall], maxDistance: 100)
        let pixels = shadowMap.packedPixels(resolution: 8)

        #expect(stride(from: 3, to: pixels.count, by: 4).allSatisfy { pixels[$0] == 255 })
    }
}

struct VisionTests {
    /// A wall east of the origin, and a bright room to the north.
    func makeVision(ambient: LightLevel = .darkness, viewers: [Viewer]) -> Vision {
        Vision(ambient: ambient,
               room: LitArea(rect: CGRect(x: -50, y: 200, width: 100, height: 100), level: .bright),
               viewers: viewers,
               walls: [Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))],
               bias: 0,
               maxDistance: 1000)
    }

    @Test
    func `level(at:) is darkness in darkness without light or darkvision`() {
        let vision = makeVision(viewers: [Viewer(position: .zero)])

        #expect(vision.level(at: CGPoint(x: 0, y: 20)) == .darkness)
    }

    @Test
    func `level(at:) is ambient level without light or darkvision`() {
        let vision = makeVision(ambient: .dim, viewers: [Viewer(position: .zero)])

        #expect(vision.level(at: CGPoint(x: 0, y: 20)) == .dim)
    }

    @Test
    func `level(at:) is bright in a lit room at any distance`() {
        let vision = makeVision(viewers: [Viewer(position: .zero)])

        #expect(vision.level(at: CGPoint(x: 0, y: 250)) == .bright)
    }

    @Test
    func `level(at:) is bright then dim within carried light`() {
        let vision = makeVision(viewers: [Viewer(position: .zero, brightLightRadius: 20, dimLightRadius: 40)])

        #expect(vision.level(at: CGPoint(x: 0, y: 15)) == .bright)
        #expect(vision.level(at: CGPoint(x: 0, y: 30)) == .dim)
        #expect(vision.level(at: CGPoint(x: 0, y: 50)) == .darkness)
    }

    @Test
    func `level(at:) is darkness behind wall within carried light`() {
        let vision = makeVision(viewers: [Viewer(position: .zero, brightLightRadius: 20, dimLightRadius: 40)])

        #expect(vision.level(at: CGPoint(x: 15, y: 0)) == .darkness)
    }

    @Test
    func `level(at:) raises darkness to dim within darkvision`() {
        let vision = makeVision(viewers: [Viewer(position: .zero, darkvisionRadius: 60)])

        #expect(vision.level(at: CGPoint(x: 0, y: 30)) == .dim)
        #expect(vision.level(at: CGPoint(x: 0, y: 70)) == .darkness)
        #expect(vision.level(at: CGPoint(x: 15, y: 0)) == .darkness)
    }

    @Test
    func `level(at:) raises dim to bright within darkvision`() {
        let vision = makeVision(ambient: .dim, viewers: [Viewer(position: .zero, darkvisionRadius: 60)])

        #expect(vision.level(at: CGPoint(x: 0, y: 30)) == .bright)
        #expect(vision.level(at: CGPoint(x: 0, y: 70)) == .dim)
    }

    @Test
    func `level(at:) lets one viewer see by the light another carries`() {
        let vision = makeVision(viewers: [
            Viewer(position: CGPoint(x: -100, y: 0)),
            Viewer(position: .zero, brightLightRadius: 20, dimLightRadius: 40),
        ])

        // Lit by the second viewer; the first has line of sight to it from far outside the light.
        #expect(vision.level(at: CGPoint(x: -15, y: 0)) == .bright)
    }
}
