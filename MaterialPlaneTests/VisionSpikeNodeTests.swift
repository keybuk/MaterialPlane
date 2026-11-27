//
//  VisionSpikeNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Claude on 11/27/26.
//

#if DEBUG
import AppKit
import ImageIO
import OrderedCollections
import SpriteKit
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

/// Renders the vision spike through SpriteKit and checks the light level drawn at known points.
///
/// The map is a solid orange 600×400 image centered on the scene origin, so a point drawn in bright light is orange,
/// in dim light is grey, and unseen is black. The walls and lit room are those hard-coded in `VisionSpikeNode`.
@MainActor
struct VisionSpikeNodeTests {
    /// Pixels of a rendered map, addressable by scene coordinates.
    struct Rendering {
        let width: Int
        let height: Int
        let pixels: [UInt8]

        init(_ image: CGImage, width: Int, height: Int) throws {
            let context = try #require(CGContext(data: nil,
                                                 width: width,
                                                 height: height,
                                                 bitsPerComponent: 8,
                                                 bytesPerRow: width * 4,
                                                 space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                 bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

            let data = try #require(context.data)
            self.width = width
            self.height = height
            pixels = Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self),
                                               count: width * height * 4))
        }

        /// Returns the color drawn at a scene position; the first row of pixels is the top of the map.
        func color(at point: CGPoint) -> [Int] {
            let x = Int((point.x + CGFloat(width) / 2).rounded(.down))
            let y = Int((CGFloat(height) / 2 - point.y).rounded(.down))
            let index = (y * width + x) * 4
            return [Int(pixels[index]), Int(pixels[index + 1]), Int(pixels[index + 2])]
        }
    }

    /// A scene showing the vision spike, in a view that can render it.
    struct Fixture {
        let dungeon: Dungeon
        let scene: DungeonScene
        let view: DungeonSceneView
        let window: TestDungeonSceneWindow
        let mapNode: MapNode
        let tokenKey: Dungeon.Key
    }

    /// Writes a 600×400 map image to a temporary file.
    /// - Parameter striped: `false` for solid orange; `true` to add vertical black stripes, which have outlines.
    func makeMapImage(striped: Bool = false) throws -> URL {
        let context = try #require(CGContext(data: nil,
                                             width: 600,
                                             height: 400,
                                             bitsPerComponent: 8,
                                             bytesPerRow: 600 * 4,
                                             space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(red: 1, green: 0.5, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 600, height: 400))
        if striped {
            context.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
            for x in stride(from: 0, to: 600, by: 20) {
                context.fill(CGRect(x: x, y: 0, width: 10, height: 400))
            }
        }
        let image = try #require(context.makeImage())

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("vision-spike-\(UUID().uuidString).png")
        let destination = try #require(CGImageDestinationCreateWithURL(url as CFURL,
                                                                       UTType.png.identifier as CFString,
                                                                       1,
                                                                       nil))
        CGImageDestinationAddImage(destination, image, nil)
        try #require(CGImageDestinationFinalize(destination))
        return url
    }

    /// Creates a scene with the map centered on the origin and a torch-carrying token in the east half of the room.
    func makeFixture(stripedMap: Bool = false) throws -> Fixture {
        let dungeon = Dungeon()
        dungeon.camera[.dungeonMaster].debugOptions[.visionSpike] = true

        let mapKeys = try dungeon.addMaps([
            Map(fileWrapper: FileWrapper(url: makeMapImage(striped: stripedMap))),
        ])
        let tokenKeys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: 1)
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: mapKeys[0].nodeName) as? MapNode)
        #expect(mapNode.spriteNode?.shader != nil)

        return Fixture(dungeon: dungeon,
                       scene: scene,
                       view: view,
                       window: window,
                       mapNode: mapNode,
                       tokenKey: tokenKeys[0])
    }

    /// Renders the map of a fixture.
    ///
    /// SpriteKit reports a shader that fails to compile on stderr and then draws the sprite unshaded, so stderr is
    /// captured while rendering and a failure recorded as an issue.
    func render(_ fixture: Fixture) throws -> Rendering {
        let logURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("vision-spike-\(UUID().uuidString).log")
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        let logHandle = try FileHandle(forWritingTo: logURL)
        let savedStderr = dup(STDERR_FILENO)
        dup2(logHandle.fileDescriptor, STDERR_FILENO)

        let texture = fixture.view.texture(from: fixture.mapNode)
        let image = texture?.cgImage()

        fflush(stderr)
        dup2(savedStderr, STDERR_FILENO)
        close(savedStderr)
        try logHandle.close()

        let log = try String(contentsOf: logURL, encoding: .utf8)
        if let range = log.range(of: "error:") ?? log.range(of: "failed") {
            Issue.record("Shader failed to compile: \(log[range.lowerBound...].prefix(600))")
        }

        return try Rendering(#require(image), width: 600, height: 400)
    }

    func isOrange(_ color: [Int]) -> Bool {
        abs(color[0] - 255) < 16 && abs(color[1] - 128) < 16 && color[2] < 16
    }

    func isGrey(_ color: [Int]) -> Bool {
        abs(color[0] - color[1]) < 8 && abs(color[1] - color[2]) < 8 && color[0] > 60
    }

    func isBlack(_ color: [Int]) -> Bool {
        color.allSatisfy { $0 < 16 }
    }

    /// Control for the other tests: confirms that rendering to a texture applies a sprite's shader at all.
    @Test
    func `rendering applies shaders`() throws {
        let fixture = try makeFixture()
        fixture.mapNode.spriteNode?.shader = SKShader(source: "void main() { gl_FragColor = vec4(0.0, 0.0, 1.0, 1.0); }")
        let rendering = try render(fixture)

        let color = rendering.color(at: .zero)
        #expect(color[0] < 16 && color[1] < 16 && color[2] > 240, "trivial shader: \(color)")
    }

    @Test
    func `renders light levels`() throws {
        let rendering = try render(makeFixture())

        // Next to the torch.
        let nearTorch = rendering.color(at: CGPoint(x: 75, y: -75))
        #expect(isOrange(nearTorch), "near torch: \(nearTorch)")

        // Through the doorway in the east wall, beyond the torch's bright light but within its dim light.
        let throughDoorway = rendering.color(at: CGPoint(x: 280, y: -25))
        #expect(isGrey(throughDoorway), "through doorway: \(throughDoorway)")

        // In the lit west half of the room, seen past the open north end of the interior wall.
        let pastInteriorWall = rendering.color(at: CGPoint(x: -25, y: 140))
        #expect(isOrange(pastInteriorWall), "past interior wall: \(pastInteriorWall)")

        // In the lit west half of the room, but hidden behind the interior wall.
        let behindInteriorWall = rendering.color(at: CGPoint(x: -100, y: -75))
        #expect(isBlack(behindInteriorWall), "behind interior wall: \(behindInteriorWall)")

        // Outside the room, hidden behind the east wall.
        let behindEastWall = rendering.color(at: CGPoint(x: 280, y: 150))
        #expect(isBlack(behindEastWall), "behind east wall: \(behindEastWall)")

        // Mirror images of the doorway and interior wall samples, which catch a vertically flipped rendering.
        let mirroredDoorway = rendering.color(at: CGPoint(x: 280, y: 25))
        #expect(isBlack(mirroredDoorway), "mirrored doorway: \(mirroredDoorway)")
        let mirroredInteriorWall = rendering.color(at: CGPoint(x: -25, y: -140))
        #expect(isBlack(mirroredInteriorWall), "mirrored interior wall: \(mirroredInteriorWall)")
    }

    @Test
    func `renders vision up to walls and no further`() throws {
        let rendering = try render(makeFixture())

        // Either side of the east wall, which is at x = 200.
        let insideEastWall = rendering.color(at: CGPoint(x: 197, y: 50))
        #expect(isOrange(insideEastWall), "inside east wall: \(insideEastWall)")
        let outsideEastWall = rendering.color(at: CGPoint(x: 203, y: 50))
        #expect(isBlack(outsideEastWall), "outside east wall: \(outsideEastWall)")

        // Either side of the south wall, which is at y = -150.
        let insideSouthWall = rendering.color(at: CGPoint(x: 100, y: -147))
        #expect(isOrange(insideSouthWall), "inside south wall: \(insideSouthWall)")
        let outsideSouthWall = rendering.color(at: CGPoint(x: 100, y: -153))
        #expect(isBlack(outsideSouthWall), "outside south wall: \(outsideSouthWall)")

        // Beyond the interior wall, which is at x = 0 and right beside the token.
        let beyondInteriorWall = rendering.color(at: CGPoint(x: -3, y: -25))
        #expect(isBlack(beyondInteriorWall), "beyond interior wall: \(beyondInteriorWall)")

        // The pillar, which covers (100, 50) to (125, 75): just outside and just inside its nearest corner, and its
        // center.
        let outsidePillar = rendering.color(at: CGPoint(x: 97, y: 47))
        #expect(isOrange(outsidePillar), "outside pillar: \(outsidePillar)")
        let insidePillarCorner = rendering.color(at: CGPoint(x: 103, y: 53))
        #expect(isBlack(insidePillarCorner), "inside pillar corner: \(insidePillarCorner)")
        let insidePillar = rendering.color(at: CGPoint(x: 112, y: 62))
        #expect(isBlack(insidePillar), "inside pillar: \(insidePillar)")
    }

    @Test
    func `renders the same as the reference at every point not within a pixel of an edge`() throws {
        let rendering = try render(makeFixture())

        // The same vision as `VisionSpikeNode` builds for the fixture.
        let vision = Vision(ambient: .darkness,
                            room: VisionSpikeNode.room(gridSize: 50),
                            viewers: [
                                Viewer(position: CGPoint(x: 25, y: -25), brightLightRadius: 200, dimLightRadius: 400),
                            ],
                            walls: VisionSpikeNode.walls(gridSize: 50),
                            bias: 0,
                            maxDistance: 10000)

        // Sample the centers of a grid of pixels, skipping any where the reference changes within a pixel, since
        // those are on an edge and are antialiased.
        let neighbors: [(CGFloat, CGFloat)] = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]
        var compared = 0
        var mismatches: [String] = []
        for y in stride(from: CGFloat(-197.5), through: 197.5, by: 3) {
            for x in stride(from: CGFloat(-297.5), through: 297.5, by: 3) {
                let level = vision.level(at: CGPoint(x: x, y: y))
                guard neighbors.allSatisfy({ vision.level(at: CGPoint(x: x + $0.0, y: y + $0.1)) == level })
                else { continue }

                compared += 1
                let color = rendering.color(at: CGPoint(x: x, y: y))
                let matches = switch level {
                case .bright: isOrange(color)
                case .dim: isGrey(color)
                case .darkness: isBlack(color)
                }
                if !matches {
                    mismatches.append("(\(x), \(y)) \(level) \(color)")
                }
            }
        }

        #expect(compared > 20000)
        #expect(mismatches.isEmpty, "\(mismatches.count) of \(compared) differ: \(mismatches.prefix(6))")
    }

    @Test
    func `renders no outlines beyond what is currently seen`() throws {
        // On the first frame everything revealed is also currently seen, so nothing may be drawn as an outline.
        // On the striped map an outline is the only thing drawn near-white: stripes are orange and black in bright
        // light, and mid-grey and black in dim light.
        let rendering = try render(makeFixture(stripedMap: true))

        var outlinePixels = 0
        for index in stride(from: 0, to: rendering.pixels.count, by: 4)
            where rendering.pixels[index..<index + 3].allSatisfy({ $0 > 200 })
        {
            outlinePixels += 1
        }
        #expect(outlinePixels == 0, "\(outlinePixels) outline pixels drawn outside the current vision")
    }

    @Test
    func `renders outlines where previously seen`() throws {
        let fixture = try makeFixture(stripedMap: true)

        // Move the token out of the room through the doorway, so the east half of the room is no longer seen.
        let token = try #require(fixture.dungeon.tokens[fixture.tokenKey])
        fixture.dungeon.moveTokens([fixture.tokenKey], by: CGPoint(x: 275, y: 175) - token.position)
        fixture.scene.update(ProcessInfo.processInfo.systemUptime)

        let rendering = try render(fixture)

        // Row of samples across the stripes in the east half of the room, which the token saw before it moved and is
        // now hidden by the east wall: stripe edges are drawn as light outlines on black.
        let seenBefore = stride(from: 40, to: 120, by: 1).map { rendering.color(at: CGPoint(x: $0, y: -100)) }
        #expect(seenBefore.contains { $0[0] > 128 }, "previously seen has no outlines")
        #expect(seenBefore.contains { isBlack($0) }, "previously seen is not black between outlines")
        #expect(seenBefore.allSatisfy { abs($0[0] - $0[1]) < 8 && abs($0[1] - $0[2]) < 8 },
                "previously seen is not black and white")

        // Row of samples in the west half of the room hidden behind the interior wall, which was never seen.
        let neverSeen = stride(from: -180, to: -100, by: 1).map { rendering.color(at: CGPoint(x: $0, y: -100)) }
        #expect(neverSeen.allSatisfy { isBlack($0) }, "never seen is not black")
    }
}
#endif
