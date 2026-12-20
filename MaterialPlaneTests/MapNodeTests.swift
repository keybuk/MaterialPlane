//
//  MapNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/23/26.
//

import ExpectToEventuallyEqual
import Foundation
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct MapAnchorNodeTests {
    @Test
    func `anchorPoint sets and gets SpriteNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.anchorPoint = .bottomLeft

        #expect(mapNode.spriteNode?.anchorPoint == .bottomLeft)
        #expect(mapNode.anchorPoint == .bottomLeft)
    }

    @Test
    func `anchorPoint sets and gets VideoNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.anchorPoint = .bottomLeft

        #expect(mapNode.videoNode?.anchorPoint == .bottomLeft)
        #expect(mapNode.anchorPoint == .bottomLeft)
    }

    @Test
    func `anchorPoint ignores infinite VideoNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.videoNode?.anchorPoint = CGPoint(x: CGFloat.infinity, y: CGFloat.infinity)

        #expect(mapNode.anchorPoint == .center)
    }

    @Test
    func `anchorPoint ignores NaN VideoNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.videoNode?.anchorPoint = CGPoint(x: CGFloat.nan, y: CGFloat.nan)

        #expect(mapNode.anchorPoint == .center)
    }
}

@MainActor
struct MapNodeBoundsTests {
    @Test
    func `bounds returns SpriteNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.spriteNode?.size)))
    }

    @Test
    func `bounds returns SpriteNode size ignoring scale`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.scale = .square(2)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.spriteNode?.size)))
    }

    @Test
    func `bounds returns SpriteNode size adjusted for anchor point`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.anchorPoint = .bottomLeft

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.spriteNode?.size),
                                             anchorPoint: .bottomLeft))
    }

    @Test
    func `bounds returns VideoNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.videoNode?.size = CGSize(width: 1920, height: 1080)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.videoNode?.size)))
    }

    @Test
    func `bounds returns VideoNode size ignoring scale`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.videoNode?.size = CGSize(width: 1920, height: 1080)
        mapNode.scale = .square(2)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.videoNode?.size)))
    }

    @Test
    func `bounds ignores infinite VideoNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.videoNode?.size = .square(.infinity)

        #expect(mapNode.bounds == .zero)
    }

    @Test
    func `bounds ignores NaN VideoNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.videoNode?.size = .square(.nan)

        #expect(mapNode.bounds == .zero)
    }
}

@MainActor
struct MapNodeInitTests {
    @Test
    func `init(forKey:url:) sets expected values`() throws {
        let key = Dungeon.Key()
        let map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: key, url: #require(map.asset).url)

        #expect(mapNode.key == key)
        #expect(mapNode.zPosition == DungeonScene.ZPosition.maps.rawValue)
    }

    @Test
    func `init(forKey:url:) creates SpriteNode for image`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)

        #expect(mapNode.videoNode == nil)

        #expect(mapNode.spriteNode != nil)
        #expect(mapNode.spriteNode?.parent == mapNode)
        #expect(mapNode.spriteNode?.position == .zero)
        #expect(mapNode.spriteNode?.anchorPoint == .center)

        // Pixel size of the resource.
        #expect(mapNode.spriteNode?.size == CGSize(width: 3220, height: 2240))
    }

    @Test
    func `init(forKey:url:) creates VideoNode for video`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)

        #expect(mapNode.spriteNode == nil)

        #expect(mapNode.videoNode != nil)
        #expect(mapNode.videoNode?.parent == mapNode)
        #expect(mapNode.videoNode?.position == .zero)
        #expect(mapNode.videoNode?.anchorPoint == .center)

        // Video won't be loaded yet.
        #expect(mapNode.videoNode?.size == .zero)
    }

    @Test
    func `init(forKey:url:) sizes VideoNode once video is loaded`() async throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            asset: .url(URL.resource("map-forest-cottage-32x18", extension: "mp4")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        mapNode.map = map

        try await expectToEventuallyEqual(actual: {
            mapNode.videoNode?.size != .zero
        }, expected: true, timeout: 30)

        let size = try #require(mapNode.videoNode?.size)
        #expect(size.width > 0)
        #expect(size.height > 0)
        #expect((size.width / size.height).isAlmostEqual(to: 32.0 / 18.0, tolerance: 0.01))

        // The next update lays the node out again, now that the size is known.
        #expect(mapNode.map == nil)
    }
}

@MainActor
struct MapNodeUpdateTests {
    private func makeScene() -> DungeonScene {
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)

        let cameraNode = CameraNode()
        scene.addChild(cameraNode)
        scene.cameraNode = cameraNode

        return scene
    }

    @Test
    func `update(from:) returns false if no changes made`() throws {
        let scene = makeScene()
        let map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        #expect(mapNode.update(from: map) == false)
    }

    @Test
    func `update(from:) updates position`() throws {
        let scene = makeScene()
        var map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        map.position = CGPoint(x: 200, y: 150)

        #expect(mapNode.update(from: map) == true)
        #expect(mapNode.position == map.position)
    }

    @Test
    func `update(from:) updates zRotation`() throws {
        let scene = makeScene()
        var map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        map.rotation = .pi / 4

        #expect(mapNode.update(from: map) == true)
        #expect(mapNode.zRotation.isAlmostEqual(to: map.rotation, tolerance: 1e-6))
    }

    @Test
    func `update(from:) updates scale and anchor point from grid`() throws {
        let scene = makeScene()
        var map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        map.grid = CGRect(origin: CGPoint(x: -70, y: 0), size: .square(140))

        #expect(mapNode.update(from: map) == true)
        #expect(mapNode.scale.isAlmostEqual(to: scene.dungeon.gridSize / CGSize.square(140)))
        #expect(mapNode.anchorPoint.isAlmostEqual(to: CGPoint(x: 1540, y: 1120) / CGSize(width: 3220, height: 2240)))
    }

    @Test
    func `update(from:) selects closest anchor point to actual center`() throws {
        let scene = makeScene()
        var map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        map.grid = CGRect(origin: CGPoint(x: -210, y: 280), size: .square(140))

        #expect(mapNode.update(from: map) == true)
        #expect(mapNode.scale.isAlmostEqual(to: scene.dungeon.gridSize / CGSize.square(140)))
        #expect(mapNode.anchorPoint.isAlmostEqual(to: CGPoint(x: 1540, y: 1120) / CGSize(width: 3220, height: 2240)))
    }

    @Test
    func `update(from:) moves and scales the camera when the map is scaled`() throws {
        let scene = makeScene()
        var map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        scene.cameraNode.position = CGPoint(x: 100, y: 100)
        scene.cameraNode.scale = .square(0.5)
        _ = mapNode.update(from: map)

        map.grid = CGRect(origin: CGPoint(x: -70, y: 0), size: .square(140))

        #expect(mapNode.update(from: map) == true)

        // Test the correctness of the camera movement by calculating it in a different way, since the test has access
        // to a key piece of information that MapNode does not: the previous grid size.
        //
        // The expected scale is camera scale adjusted by the ratio of the previous grid size to the new.
        let scaleChange = scene.dungeon.gridSize / .square(140)
        let expectedScale = .square(0.5) * scaleChange

        // The expected position moves by two parts, the scale change results in the camera position moving by the
        // same ratio, while the change in zero point results in the camera position moving by the equivalent in the
        // new map scale itself.
        let anchorPointChange = CGPoint(x: 1610, y: 1120) - CGPoint(x: 1540, y: 1120)
        let expectedPosition = CGPoint(x: 100, y: 100) * scaleChange + anchorPointChange * mapNode.scale

        #expect(scene.cameraNode.scale.isAlmostEqual(to: expectedScale))
        #expect(scene.cameraNode.position.isAlmostEqual(to: expectedPosition, tolerance: 1e-4))
    }

    @Test
    func `update(from:) moves and scales the camera by the ratio of change`() throws {
        let scene = makeScene()
        var map = try Map(
            grid: CGRect(origin: CGPoint(x: -70, y: 0), size: .square(140)),
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        scene.cameraNode.position = CGPoint(x: 100, y: 100)
        scene.cameraNode.scale = .square(0.5)

        map.grid = CGRect(origin: CGPoint(x: 50, y: 0), size: .square(100))

        #expect(mapNode.update(from: map) == true)

        // Test the correctness of the camera movement by calculating it in a different way, since the test has access
        // to a key piece of information that MapNode does not: the previous grid size.
        //
        // The expected scale is camera scale adjusted by the ratio of the previous grid size to the new.
        let scaleChange = .square(140) / .square(100)
        #expect(scene.cameraNode.scale.isAlmostEqual(to: .square(0.5) * scaleChange))

        // The expected position moves by two parts, the scale change results in the camera position moving by the
        // same ratio, while the change in zero point results in the camera position moving by the equivalent in the
        // new map scale itself.
        let anchorPointChange = CGPoint(x: 1540, y: 1120) - CGPoint(x: 1660, y: 1120)
        #expect(scene.cameraNode.position.isAlmostEqual(
            to: CGPoint(x: 100, y: 100) * scaleChange + anchorPointChange * mapNode.scale,
            tolerance: 1e-4,
        ))
    }

    @Test
    func `update(from:) doesn't change the camera when out of view`() throws {
        let scene = makeScene()
        var map = try Map(
            asset: .url(URL.resource("map-winter-camp-day-23x16", extension: "webp")),
        )
        let mapNode = try MapNode(forKey: Dungeon.Key(), url: #require(map.asset).url)
        scene.addChild(mapNode)
        scene.cameraNode.position = CGPoint(x: 10000, y: 10000)
        scene.cameraNode.scale = .square(0.5)
        _ = mapNode.update(from: map)

        map.grid = CGRect(origin: CGPoint(x: -70, y: 0), size: .square(140))

        #expect(mapNode.update(from: map) == true)
        #expect(scene.cameraNode.scale == .square(0.5))
        #expect(scene.cameraNode.position == CGPoint(x: 10000, y: 10000))
    }
}
