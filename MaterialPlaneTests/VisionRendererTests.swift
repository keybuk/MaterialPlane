//
//  VisionRendererTests.swift
//  MaterialPlaneTests
//
//  Created by Claude on 11/27/26.
//

#if DEBUG
import CoreGraphics
import Metal
import Testing
@testable import MaterialPlane

/// Renders vision with Metal and compares it against the reference rules in `Vision`.
///
/// The map is 600×400 pixels centered on the scene origin, one pixel per point. The walls and lit room are those
/// hard-coded in `VisionSpikeNode`.
@MainActor
struct VisionRendererTests {
    let geometry = VisionRenderer.Geometry(origin: CGPoint(x: -300, y: -200),
                                           axisU: CGVector(dx: 600, dy: 0),
                                           axisV: CGVector(dx: 0, dy: 400))
    let walls = VisionSpikeNode.walls(gridSize: 50)
    let room = VisionSpikeNode.room(gridSize: 50)

    /// A viewer carrying a torch in the east half of the room.
    let torchBearer = Viewer(position: CGPoint(x: 25, y: -25), brightLightRadius: 200, dimLightRadius: 400)

    func makeRenderer() throws -> VisionRenderer {
        let device = try #require(MTLCreateSystemDefaultDevice())
        return try VisionRenderer(device: device, width: 600, height: 400)
    }

    /// Returns the index of the pixel containing a scene position; the first row of pixels is the top of the map.
    func pixelIndex(at point: CGPoint) -> Int {
        let x = Int((point.x + 300).rounded(.down))
        let y = Int((200 - point.y).rounded(.down))
        return y * 600 + x
    }

    /// Returns the level a pixel of the sight texture shows, or `nil` if it is partly covered.
    func level(inSight pixels: [UInt8], at point: CGPoint) -> LightLevel? {
        let index = pixelIndex(at: point) * 2
        let bright = pixels[index], dim = pixels[index + 1]
        return if bright >= 250 {
            .bright
        } else if bright <= 5, dim >= 250 {
            .dim
        } else if dim <= 5 {
            .darkness
        } else {
            nil
        }
    }

    /// Renders the viewers, and compares the center of a grid of pixels against the reference.
    ///
    /// Pixels where the reference changes within a pixel are skipped, since those are on an edge and antialiased.
    func expectSightMatchesReference(ambient: LightLevel = .darkness,
                                     viewers: [Viewer],
                                     sourceLocation: SourceLocation = #_sourceLocation)
        throws
    {
        let renderer = try makeRenderer()
        try renderer.render(ambient: ambient, room: room, viewers: viewers, walls: walls, geometry: geometry)
        let pixels = try renderer.pixels(of: renderer.sightTexture)

        let vision = Vision(ambient: ambient, room: room, viewers: viewers, walls: walls, bias: 0, maxDistance: 10000)

        let neighbors: [(CGFloat, CGFloat)] = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]
        var compared = 0
        var mismatches: [String] = []
        var levels: Set<LightLevel> = []
        for y in stride(from: CGFloat(-197.5), through: 197.5, by: 3) {
            for x in stride(from: CGFloat(-297.5), through: 297.5, by: 3) {
                let expected = vision.level(at: CGPoint(x: x, y: y))
                guard neighbors.allSatisfy({ vision.level(at: CGPoint(x: x + $0.0, y: y + $0.1)) == expected })
                else { continue }

                compared += 1
                levels.insert(expected)
                let rendered = level(inSight: pixels, at: CGPoint(x: x, y: y))
                if rendered != expected {
                    let index = pixelIndex(at: CGPoint(x: x, y: y)) * 2
                    mismatches.append("(\(x), \(y)) expected \(expected), got \(pixels[index]) \(pixels[index + 1])")
                }
            }
        }

        #expect(compared > 20000, sourceLocation: sourceLocation)
        #expect(levels.count == 3, "not every light level was covered: \(levels)", sourceLocation: sourceLocation)
        #expect(mismatches.isEmpty,
                "\(mismatches.count) of \(compared) differ: \(mismatches.prefix(6))",
                sourceLocation: sourceLocation)
    }

    @Test
    func `sight matches the reference for a viewer carrying a torch`() throws {
        try expectSightMatchesReference(viewers: [torchBearer])
    }

    @Test
    func `sight matches the reference for a viewer with darkvision`() throws {
        try expectSightMatchesReference(viewers: [
            Viewer(position: CGPoint(x: 125, y: 125), darkvisionRadius: 150),
        ])
    }

    @Test
    func `sight matches the reference for several viewers`() throws {
        try expectSightMatchesReference(viewers: [
            torchBearer,
            Viewer(position: CGPoint(x: -125, y: 75), darkvisionRadius: 150),
            Viewer(position: CGPoint(x: 275, y: 175)),
        ])
    }

    @Test
    func `sight matches the reference in dim ambient light`() throws {
        try expectSightMatchesReference(ambient: .dim, viewers: [
            torchBearer,
            Viewer(position: CGPoint(x: -125, y: 75), darkvisionRadius: 150),
        ])
    }

    @Test
    func `fog of war accumulates what has been seen`() throws {
        let renderer = try makeRenderer()

        // What the viewer saw from inside the room stays in the fog after it leaves through the doorway and the
        // east wall hides the room from it.
        try renderer.render(ambient: .darkness, room: room, viewers: [torchBearer], walls: walls, geometry: geometry)
        var movedViewer = torchBearer
        movedViewer.position = CGPoint(x: 275, y: 175)
        try renderer.render(ambient: .darkness, room: room, viewers: [movedViewer], walls: walls, geometry: geometry)

        let sight = try renderer.pixels(of: renderer.sightTexture)
        let fog = try renderer.pixels(of: renderer.fogTexture)

        // In the east half of the room: seen before, not now.
        let seenBefore = CGPoint(x: 75.5, y: -99.5)
        #expect(level(inSight: sight, at: seenBefore) == .darkness)
        #expect(fog[pixelIndex(at: seenBefore)] == 255)

        // Beside the viewer outside the room: seen now.
        let seenNow = CGPoint(x: 260.5, y: 180.5)
        #expect(level(inSight: sight, at: seenNow) == .bright)
        #expect(fog[pixelIndex(at: seenNow)] == 255)

        // In the west half of the room behind the interior wall: never seen.
        let neverSeen = CGPoint(x: -140.5, y: -99.5)
        #expect(level(inSight: sight, at: neverSeen) == .darkness)
        #expect(fog[pixelIndex(at: neverSeen)] == 0)
    }

    @Test
    func `fog of war is exactly what has been seen`() throws {
        let renderer = try makeRenderer()
        try renderer.render(ambient: .darkness, room: room, viewers: [torchBearer], walls: walls, geometry: geometry)

        // After a single render the fog is the at-least-dim coverage of the sight, pixel for pixel, including along
        // antialiased edges, so there is nothing revealed beyond what is seen.
        let sight = try renderer.pixels(of: renderer.sightTexture)
        let fog = try renderer.pixels(of: renderer.fogTexture)
        let differing = fog.indices.count(where: { fog[$0] != sight[$0 * 2 + 1] })
        #expect(differing == 0)
    }

    @Test
    func `resetFog() discards the fog of war`() throws {
        let renderer = try makeRenderer()
        try renderer.render(ambient: .darkness, room: room, viewers: [torchBearer], walls: walls, geometry: geometry)

        renderer.resetFog()
        var movedViewer = torchBearer
        movedViewer.position = CGPoint(x: 275, y: 175)
        try renderer.render(ambient: .darkness, room: room, viewers: [movedViewer], walls: walls, geometry: geometry)

        let fog = try renderer.pixels(of: renderer.fogTexture)
        #expect(fog[pixelIndex(at: CGPoint(x: 75.5, y: -99.5))] == 0)
    }
}
#endif
