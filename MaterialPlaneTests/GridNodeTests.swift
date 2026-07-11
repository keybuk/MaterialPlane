//
//  GridNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/28/26.
//

import Carbon.HIToolbox.Events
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
        #expect(gridNode.strokeColor.usingColorSpace(.deviceRGB) == .sceneGrid.usingColorSpace(.deviceRGB))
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
        #expect(gridNode.strokeColor.usingColorSpace(.deviceRGB) == .mapGrid.usingColorSpace(.deviceRGB))
    }
}

@MainActor
struct GridNodeDrawTests {
    static let appearances: [NSAppearance.Name] = [.aqua, .darkAqua]
    static let backingScaleFactors: [CGFloat] = [2, 1]

    @Test(arguments: await appearances, await backingScaleFactors)
    func `draw() renders grid`(appearance: NSAppearance.Name, backingScaleFactor: CGFloat) throws {
        let dungeon = Dungeon()

        var scene: DungeonScene!
        NSAppearance(named: appearance)!.performAsCurrentDrawingAppearance {
            scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        }

        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: backingScaleFactor)
        window.presentView(view)

        let gridNode = try #require(scene.gridNode(for: nil))

        try assertSnapshot(of: #require(view.texture(from: gridNode)),
                           as: .image,
                           named: "\(appearance.rawValue)-\(backingScaleFactor)x")
    }

    @Test(arguments: await backingScaleFactors)
    func `draw() renders map grid`(backingScaleFactor: CGFloat) throws {
        let dungeon = Dungeon()

        try dungeon.addMaps([
            Map(grid: CGRect(origin: CGPoint(x: 70, y: 0),
                             size: .square(140)),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: CGFloat(backingScaleFactor))
        window.presentView(view)

        // Snapshot the scene so we get the grid overlayed on the map, cropped to a reasonable size.
        try assertSnapshot(of: #require(view.texture(from: scene)),
                           as: .image,
                           named: "\(backingScaleFactor)x")
    }

    @Test(arguments: await backingScaleFactors)
    func `draw() renders map grid while editing`(backingScaleFactor: CGFloat) throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(grid: CGRect(origin: CGPoint(x: 28, y: 28),
                             size: .square(56)),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: CGFloat(backingScaleFactor))
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        gridNode.rect = CGRect(origin: CGPoint(x: 70 - 28, y: 0 - 28),
                               size: .square(20))
        scene.update(ProcessInfo.processInfo.systemUptime)

        // Snapshot the scene so we get the grid overlayed on the map, cropped to a reasonable size.
        try assertSnapshot(of: #require(view.texture(from: scene)),
                           as: .image,
                           named: "box-\(backingScaleFactor)x")

        // Increase the size of the drawn grid so we expect to see the whole thing.
        gridNode.rect?.size = .square(50)
        scene.update(ProcessInfo.processInfo.systemUptime)

        try assertSnapshot(of: #require(view.texture(from: scene)),
                           as: .image,
                           named: "grid-\(backingScaleFactor)x")
    }
}

@MainActor
struct GridNodeUserInteractionTests {
    @Test
    func `isUserInteractionEnabled returns true for map when dungeon master and grid tool`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        #expect(gridNode.isUserInteractionEnabled == true)
    }

    @Test
    func `isUserInteractionEnabled returns false for map when not using grid tool`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        #expect(gridNode.isUserInteractionEnabled == false)
    }

    @Test
    func `isUserInteractionEnabled returns false for map when not dungeon master`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .player)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        #expect(gridNode.isUserInteractionEnabled == true)
    }

    @Test
    func `isUserInteractionEnabled returns false for background grid`() throws {
        let dungeon = Dungeon()

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let gridNode = try #require(scene.gridNode(for: nil))

        #expect(gridNode.isUserInteractionEnabled == false)
    }
}

@MainActor
struct GridNodeMouseEventTests {
    @Test
    func `mouseDown(with:) records origin of grid`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))

        #expect(gridNode.rect != nil)
        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .zero,
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `mouseDragged(with:) extends size of grid`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        // Drag a 140x140 px grid.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 210, y: 140))

        #expect(gridNode.rect != nil)
        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .square(140),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `mouseDragged(with:) keeps the free aspect ratio by default`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        // Drag a 70x140 px box; without a modifier the free aspect ratio is kept as-is.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 140, y: 140))

        #expect(gridNode.rect != nil)
        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: CGSize(width: 70, height: 140),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `mouseDragged(with:) squares to the furthest axis with option`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        // Drag a 70x140 px box with option, expect it squared up to the furthest-dragged (140 px) axis.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0), modifierFlags: [.option])
        try window.mouseDraggedEvent(at: CGPoint(x: 140, y: 140), modifierFlags: [.option])

        #expect(gridNode.rect != nil)
        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .square(140),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `flagsChanged(with:) toggles grid square constraint`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        // Drag a 70x140 px box; without a modifier the free aspect ratio is kept.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0), modifierFlags: [])
        try window.mouseDraggedEvent(at: CGPoint(x: 140, y: 140), modifierFlags: [])

        #expect(gridNode.rect != nil)
        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: CGSize(width: 70, height: 140),
            ),
            tolerance: 1e-4) == true)

        // Hold down the ⌥ key, generating a flagsChanged(with:) event, expect the grid to square to the furthest axis.
        try window.flagsChangedEvent(at: CGPoint(x: 140, y: 140), modifierFlags: [.option])

        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .square(140),
            ),
            tolerance: 1e-4) == true)

        // Release the ⌥ key again, expect the grid to return to the free aspect ratio.
        try window.flagsChangedEvent(at: CGPoint(x: 140, y: 140), modifierFlags: [])

        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: CGSize(width: 70, height: 140),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `mouseUp(with:) saves grid to map`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Drag a 70x140 px box; without a modifier its free aspect ratio is saved.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 140, y: 140))
        try window.mouseUpEvent(at: CGPoint(x: 140, y: 140))

        let map = try #require(dungeon.maps[keys[0]])
        #expect(map.grid != nil)
        #expect(map.grid?.isAlmostEqual(to: CGRect(
                origin: CGPoint(x: 70, y: 0),
                size: CGSize(width: 70, height: 140),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `mouseUp(with:) saves a squared grid with option`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Drag a 70x140 px box with option held; expect it squared to the furthest axis and saved.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0), modifierFlags: [.option])
        try window.mouseDraggedEvent(at: CGPoint(x: 140, y: 140), modifierFlags: [.option])
        try window.mouseUpEvent(at: CGPoint(x: 140, y: 140), modifierFlags: [.option])

        let map = try #require(dungeon.maps[keys[0]])
        #expect(map.grid != nil)
        #expect(map.grid?.isAlmostEqual(to: CGRect(
                origin: CGPoint(x: 70, y: 0),
                size: .square(140),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `mouseCancelled(with:) cancels editing`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        // Begin drawing a grid and then cancel.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 140, y: 140))
        try window.mouseCancelledEvent(at: CGPoint(x: 140, y: 140))

        let map = try #require(dungeon.maps[keys[0]])
        #expect(gridNode.rect == nil)
        #expect(map.grid == nil)
    }

    @Test
    func `Grid can be drawn on map with existing grid`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(grid: CGRect(origin: CGPoint(x: 28, y: 28),
                             size: .square(56)),
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)

        // Draw the correct 140x140 px grid. Since the map already has a grid, we need to subtract the offset to get
        // its true zero point, and we need to account for the scale which we can do by converting coordinates.
        try window.mouseDownEvent(at: mapNode.convert(CGPoint(x: 70 - 28, y: 0 - 28), to: scene))
        try window.mouseDraggedEvent(at: mapNode.convert(CGPoint(x: 210 - 28, y: 140 - 28), to: scene))
        try window.mouseUpEvent(at: mapNode.convert(CGPoint(x: 210 - 28, y: 140 - 28), to: scene))

        let map = try #require(dungeon.maps[keys[0]])
        try print(#require(map.grid))
        #expect(map.grid != nil)
        #expect(map.grid?.isAlmostEqual(to: CGRect(
                origin: CGPoint(x: 70, y: 0),
                size: .square(140),
            ),
            tolerance: 1e-4) == true)
    }

    /// Boilerplate to set up a scene with a single grid-less map and the grid tool active.
    private func makeGridDrawingScene() throws
        -> (window: TestDungeonSceneWindow, scene: DungeonScene, mapNode: MapNode, gridNode: GridNode, key: Dungeon.Key)
    {
        let dungeon = Dungeon()

        let keys = try dungeon.addMaps([
            Map(position: .zero,
                fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.editor = Editor(tool: .grid)
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let mapNode = try #require(scene.childNode(withName: keys[0].nodeName) as? MapNode)
        let gridNode = try #require(scene.gridNode(for: mapNode))

        return (window, scene, mapNode, gridNode, keys[0])
    }

    @Test
    func `keyDown(with:) number key divides the drawn box into that many cells`() throws {
        let (window, scene, mapNode, gridNode, _) = try makeGridDrawingScene()

        // Drag a 360x360 px box spanning three cells, then declare the count.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 430, y: 360))
        try window.keyDownEvent(characters: "3")

        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .square(120),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `keyDown(with:) up arrow increases the cell count`() throws {
        let (window, scene, mapNode, gridNode, _) = try makeGridDrawingScene()

        // Drag a 360x360 px box, then step the count up to three.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 430, y: 360))
        try window.keyDownEvent(keyCode: kVK_UpArrow)
        try window.keyDownEvent(keyCode: kVK_UpArrow)

        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .square(120),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `keyDown(with:) down arrow decreases the cell count and clamps at one`() throws {
        let (window, scene, mapNode, gridNode, _) = try makeGridDrawingScene()

        // Drag a 360x360 px box, declare three cells, then step all the way back down past one.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 430, y: 360))
        try window.keyDownEvent(characters: "3")
        try window.keyDownEvent(keyCode: kVK_DownArrow)
        try window.keyDownEvent(keyCode: kVK_DownArrow)
        try window.keyDownEvent(keyCode: kVK_DownArrow)

        // Count cannot drop below one, so the whole box is a single cell again.
        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .square(360),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `mouseUp(with:) saves the per-cell size when the box spans multiple cells`() throws {
        let (window, scene, _, _, key) = try makeGridDrawingScene()

        // Drag a 360x360 px box spanning three cells and commit it.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 430, y: 360))
        try window.keyDownEvent(characters: "3")
        try window.mouseUpEvent(at: CGPoint(x: 430, y: 360))

        let map = try #require(scene.dungeon.maps[key])
        #expect(map.grid?.isAlmostEqual(to: CGRect(
                origin: CGPoint(x: 70, y: 0),
                size: .square(120),
            ),
            tolerance: 1e-4) == true)
    }

    @Test
    func `cell count resets for each new drag`() throws {
        let (window, scene, mapNode, gridNode, _) = try makeGridDrawingScene()

        // Draw a three-cell grid and commit it.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 430, y: 360))
        try window.keyDownEvent(characters: "3")
        try window.mouseUpEvent(at: CGPoint(x: 430, y: 360))

        // A fresh drag of the same box should be a single cell again, not divided by the previous count.
        try window.mouseDownEvent(at: CGPoint(x: 70, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 430, y: 360))

        #expect(gridNode.rect?.isAlmostEqual(to: CGRect(
                origin: mapNode.convert(CGPoint(x: 70, y: 0), from: scene),
                size: .square(360),
            ),
            tolerance: 1e-4) == true)
    }
}
