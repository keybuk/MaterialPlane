//
//  MapCompositorTests.swift
//  MaterialPlaneTests
//
//  Created by Claude on 11/27/26.
//

#if DEBUG
import CoreGraphics
import Metal
import SpriteKit
import Testing
@testable import MaterialPlane

/// Draws a map with Metal into an offscreen target, optionally with a SpriteKit scene drawn over it by `SKRenderer`,
/// and checks the pixels.
///
/// The map is 600×400 pixels centered on the scene origin, and the target is the same size, so with the default
/// camera a pixel of the target is a point of the scene. The walls and lit room are those hard-coded in
/// `VisionSpikeNode`.
@MainActor
struct MapCompositorTests {
    let device: MTLDevice
    let geometry = VisionRenderer.Geometry(origin: CGPoint(x: -300, y: -200),
                                           axisU: CGVector(dx: 600, dy: 0),
                                           axisV: CGVector(dx: 0, dy: 400))
    let walls = VisionSpikeNode.walls(gridSize: 50)
    let room = VisionSpikeNode.room(gridSize: 50)
    let torchBearer = Viewer(position: CGPoint(x: 25, y: -25), brightLightRadius: 200, dimLightRadius: 400)

    let width = 600
    let height = 400

    init() throws {
        device = try #require(MTLCreateSystemDefaultDevice())
    }

    /// Returns a texture of an orange map.
    /// - Parameters:
    ///   - striped: `true` to add vertical black stripes, which have outlines.
    ///   - marker: Rectangle of the scene to color green.
    func makeMapTexture(striped: Bool = false, marker: CGRect? = nil) throws -> MTLTexture {
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        for row in 0..<height {
            for column in 0..<width {
                let point = CGPoint(x: CGFloat(column) - 300 + 0.5, y: 200 - CGFloat(row) - 0.5)
                let color: [UInt8] = if let marker, marker.contains(point) {
                    [0, 255, 0]
                } else if striped, column % 20 < 10 {
                    [0, 0, 0]
                } else {
                    [255, 128, 0]
                }
                pixels.replaceSubrange((row * width + column) * 4..<(row * width + column) * 4 + 3, with: color)
            }
        }

        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm,
                                                                  width: width,
                                                                  height: height,
                                                                  mipmapped: false)
        let texture = try #require(device.makeTexture(descriptor: descriptor))
        texture.replace(region: MTLRegionMake2D(0, 0, width, height),
                        mipmapLevel: 0,
                        withBytes: pixels,
                        bytesPerRow: width * 4)
        return texture
    }

    func makeTarget(format: MTLPixelFormat) throws -> MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format,
                                                                  width: width,
                                                                  height: height,
                                                                  mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .private
        return try #require(device.makeTexture(descriptor: descriptor))
    }

    /// Draws the map, then a scene over it if given, and returns the RGBA pixels of the target, top row first.
    func render(map: MTLTexture,
                vision: VisionRenderer,
                camera: MapCompositor.Camera? = nil,
                grid: MapCompositor.Grid? = nil,
                scene: SKScene? = nil)
        throws -> [UInt8]
    {
        let target = try makeTarget(format: .rgba8Unorm)
        let compositor = try MapCompositor(device: device, pixelFormat: .rgba8Unorm)
        let commandQueue = try #require(device.makeCommandQueue())
        let commandBuffer = try #require(commandQueue.makeCommandBuffer())

        let mapPass = MTLRenderPassDescriptor()
        let mapColor = try #require(mapPass.colorAttachments[0])
        mapColor.texture = target
        mapColor.loadAction = .clear
        mapColor.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        mapColor.storeAction = .store

        let encoder = try #require(commandBuffer.makeRenderCommandEncoder(descriptor: mapPass))
        let camera = camera ?? MapCompositor.Camera(sceneSize: CGSize(width: width, height: height))
        compositor.draw(map: map,
                        sight: vision.sightTexture,
                        fog: vision.fogTexture,
                        geometry: geometry,
                        camera: camera,
                        on: encoder)
        if let grid {
            compositor.draw(grid: grid, over: geometry, camera: camera, pixelsPerPoint: 1, on: encoder)
        }
        encoder.endEncoding()

        if let scene {
            // SpriteKit draws over what is already in the target, and is given a depth and stencil buffer of its
            // own since crop nodes need one.
            let scenePass = MTLRenderPassDescriptor()
            let sceneColor = try #require(scenePass.colorAttachments[0])
            sceneColor.texture = target
            sceneColor.loadAction = .load
            sceneColor.storeAction = .store

            let depthStencil = try makeTarget(format: .depth32Float_stencil8)
            let depth = try #require(scenePass.depthAttachment)
            depth.texture = depthStencil
            depth.loadAction = .clear
            depth.clearDepth = 1
            depth.storeAction = .dontCare
            let stencil = try #require(scenePass.stencilAttachment)
            stencil.texture = depthStencil
            stencil.loadAction = .clear
            stencil.storeAction = .dontCare

            let renderer = SKRenderer(device: device)
            renderer.scene = scene
            renderer.update(atTime: ProcessInfo.processInfo.systemUptime)
            renderer.render(withViewport: CGRect(x: 0, y: 0, width: width, height: height),
                            commandBuffer: commandBuffer,
                            renderPassDescriptor: scenePass)
        }

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        #expect(commandBuffer.error == nil)

        return try vision.pixels(of: target)
    }

    /// Draws a grid over the area of the map on black, and returns the RGBA pixels of the target, top row first.
    func render(grid: MapCompositor.Grid, camera: MapCompositor.Camera? = nil) throws -> [UInt8] {
        let target = try makeTarget(format: .rgba8Unorm)
        let compositor = try MapCompositor(device: device, pixelFormat: .rgba8Unorm)
        let commandQueue = try #require(device.makeCommandQueue())
        let commandBuffer = try #require(commandQueue.makeCommandBuffer())

        let pass = MTLRenderPassDescriptor()
        let color = try #require(pass.colorAttachments[0])
        color.texture = target
        color.loadAction = .clear
        color.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        color.storeAction = .store

        // The area is larger than the view, so the grid fills it however the camera looks at it.
        let area = VisionRenderer.Geometry(origin: CGPoint(x: -2000, y: -2000),
                                           axisU: CGVector(dx: 4000, dy: 0),
                                           axisV: CGVector(dx: 0, dy: 4000))
        let encoder = try #require(commandBuffer.makeRenderCommandEncoder(descriptor: pass))
        compositor.draw(grid: grid,
                        over: area,
                        camera: camera ?? MapCompositor.Camera(sceneSize: CGSize(width: width, height: height)),
                        pixelsPerPoint: 1,
                        on: encoder)
        encoder.endEncoding()

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        #expect(commandBuffer.error == nil)

        let vision = try VisionRenderer(device: device, width: 1, height: 1)
        return try vision.pixels(of: target)
    }

    /// Returns the red of a pixel of the target by its column and row.
    func red(in pixels: [UInt8], column: Int, row: Int) -> Int {
        Int(pixels[(row * width + column) * 4])
    }

    /// Returns the color of the pixel containing a scene position, with the default camera.
    func color(in pixels: [UInt8], at point: CGPoint) -> [Int] {
        let x = Int((point.x + 300).rounded(.down))
        let y = Int((200 - point.y).rounded(.down))
        let index = (y * width + x) * 4
        return [Int(pixels[index]), Int(pixels[index + 1]), Int(pixels[index + 2])]
    }

    /// Returns the center of the pixels that match, in pixels from the top-left of the target.
    func centroid(in pixels: [UInt8], where matches: (UInt8, UInt8, UInt8) -> Bool) -> CGPoint? {
        var sumX = 0.0, sumY = 0.0, count = 0.0
        for row in 0..<height {
            for column in 0..<width {
                let index = (row * width + column) * 4
                guard matches(pixels[index], pixels[index + 1], pixels[index + 2]) else { continue }
                sumX += Double(column) + 0.5
                sumY += Double(row) + 0.5
                count += 1
            }
        }
        return count > 0 ? CGPoint(x: sumX / count, y: sumY / count) : nil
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

    @Test
    func `draws the map by what is seen`() throws {
        let vision = try VisionRenderer(device: device, width: width, height: height)
        try vision.render(ambient: .darkness, room: room, viewers: [torchBearer], walls: walls, geometry: geometry)
        let pixels = try render(map: makeMapTexture(), vision: vision)

        // Next to the torch, in bright light.
        let nearTorch = color(in: pixels, at: CGPoint(x: 75, y: -75))
        #expect(isOrange(nearTorch), "near torch: \(nearTorch)")

        // Through the doorway in the east wall, in dim light.
        let throughDoorway = color(in: pixels, at: CGPoint(x: 280, y: -25))
        #expect(isGrey(throughDoorway), "through doorway: \(throughDoorway)")

        // In the lit west half of the room, seen past the open north end of the interior wall.
        let pastInteriorWall = color(in: pixels, at: CGPoint(x: -25, y: 140))
        #expect(isOrange(pastInteriorWall), "past interior wall: \(pastInteriorWall)")

        // Hidden behind the interior wall, and behind the east wall.
        let behindInteriorWall = color(in: pixels, at: CGPoint(x: -100, y: -75))
        #expect(isBlack(behindInteriorWall), "behind interior wall: \(behindInteriorWall)")
        let behindEastWall = color(in: pixels, at: CGPoint(x: 280, y: 150))
        #expect(isBlack(behindEastWall), "behind east wall: \(behindEastWall)")

        // Mirror images of the doorway and interior wall samples, which catch a vertically flipped map.
        let mirroredDoorway = color(in: pixels, at: CGPoint(x: 280, y: 25))
        #expect(isBlack(mirroredDoorway), "mirrored doorway: \(mirroredDoorway)")
        let mirroredInteriorWall = color(in: pixels, at: CGPoint(x: -25, y: -140))
        #expect(isBlack(mirroredInteriorWall), "mirrored interior wall: \(mirroredInteriorWall)")
    }

    @Test
    func `draws no outlines beside what is currently seen`() throws {
        let vision = try VisionRenderer(device: device, width: width, height: height)
        try vision.render(ambient: .darkness, room: room, viewers: [torchBearer], walls: walls, geometry: geometry)
        let pixels = try render(map: makeMapTexture(striped: true), vision: vision)

        // On the striped map an outline is the only thing drawn near-white.
        let outlinePixels = stride(from: 0, to: pixels.count, by: 4).count(where: { index in
            pixels[index..<index + 3].allSatisfy { $0 > 200 }
        })
        #expect(outlinePixels == 0)
    }

    @Test
    func `draws outlines where remembered`() throws {
        let vision = try VisionRenderer(device: device, width: width, height: height)
        try vision.render(ambient: .darkness, room: room, viewers: [torchBearer], walls: walls, geometry: geometry)
        var movedViewer = torchBearer
        movedViewer.position = CGPoint(x: 275, y: 175)
        try vision.render(ambient: .darkness, room: room, viewers: [movedViewer], walls: walls, geometry: geometry)
        let pixels = try render(map: makeMapTexture(striped: true), vision: vision)

        // Across the stripes in the east half of the room, which was seen before the viewer left: stripe edges are
        // light outlines on black.
        let remembered = stride(from: CGFloat(40.5), to: 120, by: 1).map {
            color(in: pixels, at: CGPoint(x: $0, y: -99.5))
        }
        #expect(remembered.contains { $0[0] > 128 }, "remembered has no outlines")
        #expect(remembered.contains { isBlack($0) }, "remembered is not black between outlines")
        #expect(remembered.allSatisfy { abs($0[0] - $0[1]) < 8 && abs($0[1] - $0[2]) < 8 },
                "remembered is not black and white")

        // In the west half of the room behind the interior wall, which was never seen.
        let neverSeen = stride(from: CGFloat(-179.5), to: -100, by: 1).map {
            color(in: pixels, at: CGPoint(x: $0, y: -99.5))
        }
        #expect(neverSeen.allSatisfy { isBlack($0) }, "never seen is not black")
    }

    @Test
    func `camera places the map where SpriteKit places the scene`() throws {
        // Everything is visible, so only placement is being tested.
        let vision = try VisionRenderer(device: device, width: width, height: height)
        try vision.render(ambient: .bright, room: room, viewers: [torchBearer], walls: [], geometry: geometry)

        // The camera is off-center, zoomed out, and rotated.
        let camera = MapCompositor.Camera(sceneSize: CGSize(width: width, height: height),
                                          position: CGPoint(x: 40, y: -30),
                                          scale: CGSize(width: 2, height: 2),
                                          rotation: 0.3)

        let scene = SKScene(size: camera.sceneSize)
        scene.backgroundColor = .clear
        let cameraNode = SKCameraNode()
        cameraNode.position = camera.position
        cameraNode.xScale = camera.scale.width
        cameraNode.yScale = camera.scale.height
        cameraNode.zRotation = camera.rotation
        scene.addChild(cameraNode)
        scene.camera = cameraNode

        // A green square on the map, drawn by Metal, with a smaller blue sprite at its center, drawn by SpriteKit.
        let markerCenter = CGPoint(x: 100, y: 60)
        let map = try makeMapTexture(marker: CGRect(x: markerCenter.x - 20, y: markerCenter.y - 20,
                                                    width: 40, height: 40))
        let blueSprite = SKSpriteNode(color: NSColor(deviceRed: 0, green: 0, blue: 1, alpha: 1),
                                      size: CGSize(width: 16, height: 16))
        blueSprite.position = markerCenter
        scene.addChild(blueSprite)

        // A red sprite elsewhere, to check against where the camera says it should be.
        let redCenter = CGPoint(x: -150, y: -90)
        let redSprite = SKSpriteNode(color: NSColor(deviceRed: 1, green: 0, blue: 0, alpha: 1),
                                     size: CGSize(width: 16, height: 16))
        redSprite.position = redCenter
        scene.addChild(redSprite)

        let pixels = try render(map: map, vision: vision, camera: camera, scene: scene)

        /// Returns where the camera places a scene position, in pixels from the top-left of the target.
        func expectedPixel(for point: CGPoint) -> CGPoint {
            let rows = camera.clipRows
            let clipX = CGFloat(rows.x.x) * point.x + CGFloat(rows.x.y) * point.y + CGFloat(rows.x.z)
            let clipY = CGFloat(rows.y.x) * point.x + CGFloat(rows.y.y) * point.y + CGFloat(rows.y.z)
            return CGPoint(x: (clipX + 1) / 2 * CGFloat(width), y: (1 - clipY) / 2 * CGFloat(height))
        }

        let green = try #require(centroid(in: pixels) { $0 < 60 && $1 > 200 && $2 < 60 }, "no green drawn")
        let blue = try #require(centroid(in: pixels) { $0 < 60 && $1 < 60 && $2 > 200 }, "no blue drawn")
        let red = try #require(centroid(in: pixels) { $0 > 200 && $1 < 60 && $2 < 60 }, "no red drawn")

        let expectedMarker = expectedPixel(for: markerCenter)
        let expectedRed = expectedPixel(for: redCenter)
        #expect(hypot(green.x - expectedMarker.x, green.y - expectedMarker.y) < 1,
                "map marker at \(green), expected \(expectedMarker)")
        #expect(hypot(blue.x - expectedMarker.x, blue.y - expectedMarker.y) < 1,
                "sprite at \(blue), expected \(expectedMarker)")
        #expect(hypot(red.x - expectedRed.x, red.y - expectedRed.y) < 1,
                "sprite at \(red), expected \(expectedRed)")
    }

    // MARK: Grid

    let whiteGrid = MapCompositor.Grid(spacing: .square(50), lineWidth: 2, color: .white)

    @Test
    func `Grid at actual size has lines every grid square, two points wide`() throws {
        let grid = try #require(MapCompositor.Grid(gridSize: .square(50),
                                                   cameraScale: .square(1),
                                                   pixelsPerPoint: 2,
                                                   color: .white))

        #expect(grid.spacing == .square(50))
        #expect(grid.lineWidth == 4)
        #expect(grid.divisions == 0)
    }

    @Test
    func `Grid zoomed in has lines that grow with the map`() throws {
        let grid = try #require(MapCompositor.Grid(gridSize: .square(50),
                                                   cameraScale: .square(0.5),
                                                   pixelsPerPoint: 1,
                                                   color: .white))

        #expect(grid.spacing == .square(50))
        #expect(grid.lineWidth == 4)
        #expect(grid.divisions == 0)
    }

    @Test(arguments: [(2.0, 2.0), (3.0, 4.0), (4.0, 4.0), (4.5, 8.0)])
    func `Grid zoomed out has lines every power of two grid squares, divided in two`(scale: Double,
                                                                                     multiple: Double) throws
    {
        let grid = try #require(MapCompositor.Grid(gridSize: .square(50),
                                                   cameraScale: .square(scale),
                                                   pixelsPerPoint: 1,
                                                   color: .white))

        #expect(grid.spacing == .square(50 * multiple))
        #expect(grid.lineWidth == 2)
        #expect(grid.divisions == 2)
        #expect(grid.divisionLineWidth == 1)
    }

    @Test
    func `Grid is nil when lines would be too close together`() {
        #expect(MapCompositor.Grid(gridSize: .square(5),
                                   cameraScale: .square(1),
                                   pixelsPerPoint: 1,
                                   color: .white) == nil)
    }

    @Test
    func `draws grid lines at multiples of the spacing, aligned to pixels`() throws {
        let pixels = try render(grid: whiteGrid)

        // Along a row between the horizontal lines; the scene origin is at column 300, and each line is the two
        // columns either side of its position.
        let row = 187
        for line in stride(from: 50, through: 550, by: 50) {
            #expect(red(in: pixels, column: line - 2, row: row) == 0, "column \(line - 2)")
            #expect(red(in: pixels, column: line - 1, row: row) == 255, "column \(line - 1)")
            #expect(red(in: pixels, column: line, row: row) == 255, "column \(line)")
            #expect(red(in: pixels, column: line + 1, row: row) == 0, "column \(line + 1)")
        }
        #expect((0..<width).count(where: { red(in: pixels, column: $0, row: row) != 0 }) == 24)

        // Along a column between the vertical lines; the scene origin is at row 200.
        let column = 325
        for line in stride(from: 50, through: 350, by: 50) {
            #expect(red(in: pixels, column: column, row: line - 2) == 0, "row \(line - 2)")
            #expect(red(in: pixels, column: column, row: line - 1) == 255, "row \(line - 1)")
            #expect(red(in: pixels, column: column, row: line) == 255, "row \(line)")
            #expect(red(in: pixels, column: column, row: line + 1) == 0, "row \(line + 1)")
        }
    }

    @Test
    func `draws fainter lines dividing the grid when zoomed out`() throws {
        let camera = MapCompositor.Camera(sceneSize: CGSize(width: width, height: height), scale: .square(2))
        let grid = try #require(MapCompositor.Grid(gridSize: .square(50),
                                                   cameraScale: camera.scale,
                                                   pixelsPerPoint: 1,
                                                   color: .white))
        let pixels = try render(grid: grid, camera: camera)

        // Lines are 100 points of the scene apart, which is 50 pixels, and still two pixels wide; between them is
        // a line one pixel wide at half strength.
        let row = 187
        #expect(red(in: pixels, column: 299, row: row) == 255)
        #expect(red(in: pixels, column: 300, row: row) == 255)
        #expect(red(in: pixels, column: 301, row: row) == 0)

        #expect(red(in: pixels, column: 324, row: row) == 0)
        #expect(abs(red(in: pixels, column: 325, row: row) - 128) <= 1)
        #expect(red(in: pixels, column: 326, row: row) == 0)

        #expect(red(in: pixels, column: 349, row: row) == 255)
        #expect(red(in: pixels, column: 350, row: row) == 255)
    }

    @Test
    func `draws grid lines where a rotated camera places them`() throws {
        let camera = MapCompositor.Camera(sceneSize: CGSize(width: width, height: height),
                                          position: CGPoint(x: 40, y: -30),
                                          rotation: 0.3)
        let pixels = try render(grid: whiteGrid, camera: camera)

        func redAt(_ point: CGPoint) -> Int {
            let rows = camera.clipRows
            let clipX = CGFloat(rows.x.x) * point.x + CGFloat(rows.x.y) * point.y + CGFloat(rows.x.z)
            let clipY = CGFloat(rows.y.x) * point.x + CGFloat(rows.y.y) * point.y + CGFloat(rows.y.z)
            return red(in: pixels,
                       column: Int((clipX + 1) / 2 * CGFloat(width)),
                       row: Int((1 - clipY) / 2 * CGFloat(height)))
        }

        // On lines of the scene, and in the middle of grid squares.
        #expect(redAt(CGPoint(x: 0, y: 37)) > 128)
        #expect(redAt(CGPoint(x: 150, y: -112)) > 128)
        #expect(redAt(CGPoint(x: 62, y: -50)) > 128)
        #expect(redAt(CGPoint(x: 25, y: 25)) == 0)
        #expect(redAt(CGPoint(x: 125, y: -75)) == 0)
    }

    @Test
    func `draws the grid over the map whatever is seen of it`() throws {
        // Nothing is seen, so the map is black.
        let vision = try VisionRenderer(device: device, width: width, height: height)
        try vision.render(ambient: .darkness, room: room, viewers: [], walls: walls, geometry: geometry)
        let pixels = try render(map: makeMapTexture(), vision: vision, grid: whiteGrid)

        #expect(color(in: pixels, at: CGPoint(x: 0.5, y: 25.5)) == [255, 255, 255])
        #expect(color(in: pixels, at: CGPoint(x: 25.5, y: 49.5)) == [255, 255, 255])
        #expect(isBlack(color(in: pixels, at: CGPoint(x: 25.5, y: 25.5))))
    }

    /// The scene and its nodes rely on being presented in a view for events and for converting coordinates, so the
    /// same scene has to be drawable by `SKRenderer` while it remains presented in a paused view.
    @Test
    func `dungeon scene presented in a paused view draws its tokens over the map`() throws {
        let vision = try VisionRenderer(device: device, width: width, height: height)
        try vision.render(ambient: .bright, room: room, viewers: [torchBearer], walls: [], geometry: geometry)
        let map = try makeMapTexture()

        let dungeon = Dungeon()
        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])
        let scene = DungeonScene(dungeon: dungeon, role: .player)
        let view = DungeonSceneView()
        view.presentScene(scene)
        let window = TestDungeonSceneWindow(backingScaleFactor: 1)
        window.presentView(view)

        // The view no longer draws or updates the scene. SKRenderer draws nothing for a scene whose scale mode is
        // to resize to fill, which the view otherwise leaves it in.
        view.isPaused = true
        scene.scaleMode = .fill
        let sizeInView = scene.size
        scene.size = CGSize(width: width, height: height)
        scene.backgroundColor = .clear

        let mapOnly = try render(map: map, vision: vision)
        let withScene = try render(map: map, vision: vision, scene: scene)

        var changedInside = 0, changedOutside = 0
        for row in 0..<height {
            for column in 0..<width {
                let index = (row * width + column) * 4
                guard mapOnly[index..<index + 3] != withScene[index..<index + 3] else { continue }

                let point = CGPoint(x: CGFloat(column) - 300 + 0.5, y: 200 - CGFloat(row) - 0.5)
                if abs(point.x - 25) < 50, abs(point.y + 25) < 50 {
                    changedInside += 1
                } else {
                    changedOutside += 1
                }
            }
        }
        #expect(changedInside > 500, "token changed \(changedInside) pixels")
        #expect(changedOutside == 0, "scene changed \(changedOutside) pixels away from the token")

        // The scene is still presented in the view, and still converts coordinates through it.
        #expect(scene.view === view)
        scene.size = sizeInView
        let center = scene.convertPoint(fromView: CGPoint(x: view.bounds.midX, y: view.bounds.midY))
        #expect(hypot(center.x, center.y) < 1, "center of view converts to \(center), view \(view.bounds)")
        let offCenter = scene.convertPoint(fromView: CGPoint(x: view.bounds.midX + 30, y: view.bounds.midY + 20))
        #expect(hypot(offCenter.x - 30, offCenter.y - 20) < 1, "off-center converts to \(offCenter)")
    }

    @Test
    func `dungeon scene draws its tokens over the map`() throws {
        let vision = try VisionRenderer(device: device, width: width, height: height)
        try vision.render(ambient: .bright, room: room, viewers: [torchBearer], walls: [], geometry: geometry)
        let map = try makeMapTexture()

        let dungeon = Dungeon()
        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])
        let scene = DungeonScene(dungeon: dungeon, role: .player, size: CGSize(width: width, height: height))
        scene.backgroundColor = .clear

        let mapOnly = try render(map: map, vision: vision)
        let withScene = try render(map: map, vision: vision, scene: scene)

        // The scene changes pixels where the token is, and nowhere else.
        var changedInside = 0, changedOutside = 0
        var outsideBounds = CGRect.null
        for row in 0..<height {
            for column in 0..<width {
                let index = (row * width + column) * 4
                guard mapOnly[index..<index + 3] != withScene[index..<index + 3] else { continue }

                let point = CGPoint(x: CGFloat(column) - 300 + 0.5, y: 200 - CGFloat(row) - 0.5)
                // The token is 50 points across, and its shadow falls a little way outside that.
                if abs(point.x - 25) < 50, abs(point.y + 25) < 50 {
                    changedInside += 1
                } else {
                    changedOutside += 1
                    outsideBounds = outsideBounds.union(CGRect(origin: point, size: .zero))
                }
            }
        }

        #expect(changedInside > 500, "token changed \(changedInside) pixels")
        #expect(changedOutside == 0,
                "scene changed \(changedOutside) pixels away from the token, within \(outsideBounds)")
    }
}
#endif
