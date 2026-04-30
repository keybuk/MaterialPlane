//
//  GridNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/28/26.
//

import OrderedCollections
import SnapshotTesting
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct GridNodeInitTests {
    @Test
    func `init() without mapNode uses holodeck color`() {
        let gridNode = GridNode()
        #expect(gridNode.mapNode == nil)
        #expect(gridNode.strokeColor.usingColorSpace(.deviceRGB) == .holodeckGrid.usingColorSpace(.deviceRGB))
    }

    @Test
    func `init(mapNode:) uses overlay color`() throws {
        let map = try Map(
            position: .zero,
            fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"]),
        )
        let mapNode = MapNode(forKey: Dungeon.Key(), map: map)
        let gridNode = GridNode(mapNode: mapNode)
        #expect(gridNode.mapNode == mapNode)
        #expect(gridNode.strokeColor.usingColorSpace(.deviceRGB) == .overlayGrid.usingColorSpace(.deviceRGB))
    }
}

@MainActor
struct GridNodeDrawTests {
    static let backingScaleFactors = [2, 1]
    static let cameraScales: [CGFloat] = [0.5, 1.0, 1.5, 2.0]

    @Test(arguments: await cameraScales, await backingScaleFactors)
    func `draw() renders holodeck grid`(cameraScale: CGFloat, backingScaleFactor: Int) throws {
        let dungeon = Dungeon()

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: CGFloat(backingScaleFactor))
        window.presentView(view)

        let gridNode = try #require(scene.gridNode(for: nil))

        scene.setCamera(scale: .square(cameraScale))
        scene.update(ProcessInfo.processInfo.systemUptime)

        try assertSnapshot(of: #require(view.texture(from: gridNode)),
                           as: .image,
                           named: "\(cameraScale)-\(backingScaleFactor)x")
    }

    @Test(arguments: await cameraScales, await backingScaleFactors)
    func `draw() renders overlay grid`(cameraScale: CGFloat, backingScaleFactor: Int) throws {
        let dungeon = Dungeon()

        try dungeon.addMaps([
            Map(position: .zero,
                grid: CGRect(origin: CGPoint(x: 70, y: 0),
                             size: .square(140)),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: CGFloat(backingScaleFactor))
        window.presentView(view)

        scene.setCamera(scale: .square(cameraScale))
        scene.update(ProcessInfo.processInfo.systemUptime)

        // Snapshot the scene so we get the grid overlayed on the map, cropped to a reasonable size.
        try assertSnapshot(of: #require(view.texture(from: scene)),
                           as: .image,
                           named: "\(cameraScale)-\(backingScaleFactor)x")
    }
}
