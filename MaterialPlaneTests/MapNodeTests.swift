//
//  MapNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/23/26.
//

import Foundation
import SpriteKit
import Testing
@testable import MaterialPlane

struct MapNodeInitTests {
    @Test
    func `init(forKey:map:) sets expected values`() throws {
        let key = Dungeon.Key()
        let map = try Map(
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: key, map: map)

        #expect(mapNode.key == key)
        #expect(mapNode.zPosition == DungeonScene.ZPosition.maps.rawValue)
    }

    @Test
    func `init(forKey:map:) creates SpriteNode for image`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)

        #expect(mapNode.videoNode == nil)

        #expect(mapNode.spriteNode != nil)
        #expect(mapNode.spriteNode?.parent == mapNode)
        #expect(mapNode.spriteNode?.position == .zero)
        #expect(mapNode.spriteNode?.anchorPoint == .center)

        // Pixel size of the resource.
        #expect(mapNode.spriteNode?.size == CGSize(width: 3220, height: 2240))
    }

    @Test
    func `init(forKey:map:) creates VideoNode for video`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)

        #expect(mapNode.spriteNode == nil)

        #expect(mapNode.videoNode != nil)
        #expect(mapNode.videoNode?.parent == mapNode)
        #expect(mapNode.videoNode?.position == .zero)
        #expect(mapNode.videoNode?.anchorPoint == .center)

        // Video won't be loaded yet.
        #expect(mapNode.videoNode?.size == .zero)
    }
}

struct MapAnchorNodeTests {
    @Test
    func `anchorPoint sets and gets SpriteNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.anchorPoint = .bottomLeft

        #expect(mapNode.spriteNode?.anchorPoint == .bottomLeft)
        #expect(mapNode.anchorPoint == .bottomLeft)
    }

    @Test
    func `anchorPoint sets and gets VideoNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.anchorPoint = .bottomLeft

        #expect(mapNode.videoNode?.anchorPoint == .bottomLeft)
        #expect(mapNode.anchorPoint == .bottomLeft)
    }

    @Test
    func `anchorPoint ignores infinite VideoNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.videoNode?.anchorPoint = CGPoint(x: CGFloat.infinity, y: CGFloat.infinity)

        #expect(mapNode.anchorPoint == .center)
    }

    @Test
    func `anchorPoint ignores NaN VideoNode anchorPoint`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.videoNode?.anchorPoint = CGPoint(x: CGFloat.nan, y: CGFloat.nan)

        #expect(mapNode.anchorPoint == .center)
    }
}

struct MapNodeBoundsTests {
    @Test
    func `bounds returns SpriteNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.spriteNode?.size)))
    }

    @Test
    func `bounds returns SpriteNode size ignoring scale`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.scale = .square(2)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.spriteNode?.size)))
    }

    @Test
    func `bounds returns SpriteNode size adjusted for anchor point`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.anchorPoint = .bottomLeft

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.spriteNode?.size),
                                             anchorPoint: .bottomLeft))
    }

    @Test
    func `bounds returns VideoNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.videoNode?.size = CGSize(width: 1920, height: 1080)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.videoNode?.size)))
    }

    @Test
    func `bounds returns VideoNode size ignoring scale`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.videoNode?.size = CGSize(width: 1920, height: 1080)
        mapNode.scale = .square(2)

        #expect(try mapNode.bounds == CGRect(bounds: #require(mapNode.videoNode?.size)))
    }

    @Test
    func `bounds ignores infinite VideoNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.videoNode?.size = .square(.infinity)

        #expect(mapNode.bounds == .zero)
    }

    @Test
    func `bounds ignores NaN VideoNode size`() throws {
        let map = try Map(
            position: CGPoint(x: 150, y: 200),
            fileWrapper: FileWrapper(url: Resource.mapForestCottage32x18),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        mapNode.videoNode?.size = .square(.nan)

        #expect(mapNode.bounds == .zero)
    }
}

struct MapNodeUpdateTests {
    private func makeScene() -> DungeonScene {
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)

        let cameraNode = SKCameraNode()
        scene.addChild(cameraNode)
        scene.cameraNode = cameraNode

        return scene
    }

    @Test
    func `update(from:) returns true on first call`() throws {
        let scene = makeScene()
        let map = try Map(
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        scene.addChild(mapNode)

        #expect(mapNode.update(from: map) == true)
    }

    @Test
    func `update(from:) returns false if no changes made`() throws {
        let scene = makeScene()
        let map = try Map(
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        #expect(mapNode.update(from: map) == false)
    }

    @Test
    func `update(from:) updates position`() throws {
        let scene = makeScene()
        var map = try Map(
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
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
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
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
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        scene.addChild(mapNode)
        _ = mapNode.update(from: map)

        map.grid = CGRect(origin: CGPoint(x: -70, y: 0), size: .square(140))

        #expect(mapNode.update(from: map) == true)
        #expect(mapNode.scale.isAlmostEqual(to: scene.dungeon.gridSize / CGSize.square(140)))
        #expect(mapNode.anchorPoint.isAlmostEqual(to: CGPoint(x: 1540, y: 1120) / CGSize(width: 3220, height: 2240)))
    }

    @Test
    func `update(from:) moves and scales the camera when the map is scaled`() throws {
        let scene = makeScene()
        var map = try Map(
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        scene.addChild(mapNode)
        scene.cameraNode?.position = CGPoint(x: 100, y: 100)
        scene.cameraNode?.scale = .square(0.5)
        _ = mapNode.update(from: map)

        map.grid = CGRect(origin: CGPoint(x: -70, y: 0), size: .square(140))

        #expect(mapNode.update(from: map) == true)

        // Grid origin change, plus camera position, multiplied over the change in scale.
        let scaleChange = scene.dungeon.gridSize / .square(140)
        #expect(scene.cameraNode!.scale.isAlmostEqual(to: .square(0.5) * scaleChange))
        #expect(scene.cameraNode!.position.isAlmostEqual(to: CGPoint(x: 170, y: 100) * scaleChange,
                                                         tolerance: 1e-4))
    }

    @Test
    func `update(from:) doesn't change the camera when out of view`() throws {
        let scene = makeScene()
        var map = try Map(
            fileWrapper: FileWrapper(url: Resource.mapWinterCampDay23x16),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        scene.addChild(mapNode)
        scene.cameraNode?.position = CGPoint(x: 10000, y: 10000)
        scene.cameraNode?.scale = .square(0.5)
        _ = mapNode.update(from: map)

        map.grid = CGRect(origin: CGPoint(x: -70, y: 0), size: .square(140))

        #expect(mapNode.update(from: map) == true)
        #expect(scene.cameraNode?.scale == .square(0.5))
        #expect(scene.cameraNode?.position == CGPoint(x: 10000, y: 10000))
    }
}
