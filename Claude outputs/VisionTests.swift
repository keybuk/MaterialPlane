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
    @Test
    func `init with no walls has maximum depth in every direction`() {
        let shadowMap = ShadowMap(origin: .zero, walls: [], maxDistance: 100, resolution: 64)

        #expect(shadowMap.depths.count == 64)
        #expect(shadowMap.depths.allSatisfy { $0 == 100 })
    }

    @Test
    func `depth(toward:) returns distance to wall`() {
        let wall = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [wall], maxDistance: 100)

        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: 0)) - 10) < 0.01)
        #expect(shadowMap.depth(toward: CGPoint(x: -50, y: 0)) == 100)
    }

    @Test
    func `depth(toward:) is relative to origin`() {
        let wall = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))
        let shadowMap = ShadowMap(origin: CGPoint(x: 4, y: 0), walls: [wall], maxDistance: 100)

        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: 0)) - 6) < 0.01)
    }

    @Test
    func `depth(toward:) returns nearest of overlapping walls`() {
        let near = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))
        let far = Wall(start: CGPoint(x: 20, y: -10), end: CGPoint(x: 20, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [far, near], maxDistance: 100)

        #expect(abs(shadowMap.depth(toward: CGPoint(x: 50, y: 0)) - 10) < 0.01)
    }

    @Test
    func `canSee(_:) is true in front of wall and false behind`() {
        let wall = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [wall], maxDistance: 100)

        #expect(shadowMap.canSee(CGPoint(x: 5, y: 0)))
        #expect(!shadowMap.canSee(CGPoint(x: 15, y: 0)))
        #expect(shadowMap.canSee(CGPoint(x: -15, y: 0)))
    }

    @Test
    func `canSee(_:) is true past the end of a wall`() {
        let wall = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [wall], maxDistance: 100)

        #expect(shadowMap.canSee(CGPoint(x: 15, y: 30)))
    }

    @Test
    func `canSee(_:bias:) is true just behind wall`() {
        let wall = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [wall], maxDistance: 100)

        #expect(shadowMap.canSee(CGPoint(x: 11, y: 0), bias: 2))
        #expect(!shadowMap.canSee(CGPoint(x: 15, y: 0), bias: 2))
    }

    @Test
    func `canSee(_:) is false behind wall crossing the angular seam`() {
        // A wall due west spans the seam between the last and first angular bins.
        let wall = Wall(start: CGPoint(x: -10, y: -10), end: CGPoint(x: -10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [wall], maxDistance: 100)

        #expect(!shadowMap.canSee(CGPoint(x: -15, y: 0.1)))
        #expect(!shadowMap.canSee(CGPoint(x: -15, y: -0.1)))
        #expect(!shadowMap.canSee(CGPoint(x: -15, y: 12)))
        #expect(shadowMap.canSee(CGPoint(x: -5, y: 0)))
    }

    @Test
    func `canSee(_:) is false through the corner where two walls meet`() {
        let east = Wall(start: CGPoint(x: 10, y: -10), end: CGPoint(x: 10, y: 10))
        let north = Wall(start: CGPoint(x: 10, y: 10), end: CGPoint(x: -10, y: 10))
        let shadowMap = ShadowMap(origin: .zero, walls: [east, north], maxDistance: 100)

        #expect(!shadowMap.canSee(CGPoint(x: 20, y: 20)))
        #expect(!shadowMap.canSee(CGPoint(x: 20, y: 19.9)))
        #expect(!shadowMap.canSee(CGPoint(x: 19.9, y: 20)))
    }

    @Test
    func `packedPixels encodes depth as 16-bit across red and green`() {
        let wall = Wall(start: CGPoint(x: 50, y: -100), end: CGPoint(x: 50, y: 100))
        let shadowMap = ShadowMap(origin: .zero, walls: [wall], maxDistance: 100, resolution: 4)
        let pixels = shadowMap.packedPixels

        #expect(pixels.count == 16)

        // Bin 0 faces away from the wall, so has the maximum depth.
        #expect(Array(pixels[0..<4]) == [255, 255, 0, 255])

        for (bin, depth) in shadowMap.depths.enumerated() {
            let value = CGFloat(Int(pixels[bin * 4]) * 256 + Int(pixels[bin * 4 + 1]))
            #expect(abs(value / 65535 * 100 - depth) < 0.01)
        }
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
