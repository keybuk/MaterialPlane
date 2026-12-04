//
//  DungeonMetalViewTests.swift
//  MaterialPlaneTests
//
//  Created by Claude on 11/27/26.
//

#if DEBUG
import AppKit
import MetalKit
import OrderedCollections
import SpriteKit
import Testing
@testable import MaterialPlane

/// Tests switching a `DungeonSceneView` to draw with Metal, and back.
///
/// What Metal draws to the screen can't be read back, so these check the state of the views and the scene after a
/// frame is drawn; what is drawn is covered by `MapCompositorTests`.
@MainActor
struct DungeonMetalViewTests {
    let dungeon: Dungeon
    let scene: DungeonScene
    let view: DungeonSceneView
    let window: TestDungeonSceneWindow

    init() throws {
        dungeon = Dungeon()
        _ = try dungeon.addMaps([
            Map(fileWrapper: FileWrapper(url: Resource["map-winter-camp-day-23x16", extension: "webp"])),
        ])
        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        view = DungeonSceneView()
        view.presentScene(scene)
        window = TestDungeonSceneWindow()
        window.presentView(view)
    }

    var metalView: DungeonMetalView? {
        view.subviews.compactMap { $0 as? DungeonMetalView }.first
    }

    var mapSpriteNode: SKSpriteNode? {
        scene.childNodes(withType: MapNode.self).first?.spriteNode
    }

    @Test
    func `isMetalRendererEnabled is false by default`() {
        #expect(!view.isMetalRendererEnabled)
        #expect(metalView == nil)
    }

    @Test
    func `enabling the Metal renderer covers the view with a Metal view`() throws {
        view.isMetalRendererEnabled = true

        let metalView = try #require(metalView)
        #expect(view.isMetalRendererEnabled)
        #expect(metalView.frame == view.bounds)
        #expect(metalView.dungeonScene === scene)
    }

    @Test
    func `enabling the Metal renderer pauses the view but keeps the scene presented`() throws {
        view.isMetalRendererEnabled = true
        try #require(metalView).renderFrame()

        #expect(view.isPaused)
        #expect(scene.view === view)

        // The scene still converts coordinates through the view, as events rely on.
        let center = scene.convertPoint(fromView: CGPoint(x: view.bounds.midX, y: view.bounds.midY))
        #expect(hypot(center.x - scene.cameraNode.position.x, center.y - scene.cameraNode.position.y) < 1)
    }

    @Test
    func `Metal view takes no events`() throws {
        view.isMetalRendererEnabled = true

        let metalView = try #require(metalView)
        #expect(metalView.hitTest(CGPoint(x: view.bounds.midX, y: view.bounds.midY)) == nil)
    }

    @Test
    func `drawing with Metal hides the map sprite and clears the scene background`() throws {
        try #require(mapSpriteNode?.isHidden == false)

        view.isMetalRendererEnabled = true
        try #require(metalView).renderFrame()

        #expect(mapSpriteNode?.isHidden == true)
        #expect(scene.backgroundColor.alphaComponent == 0)
        #expect(scene.scaleMode == .fill)
        #expect(scene.size == view.bounds.size)
    }

    @Test
    func `drawing with Metal hides the grids, and disabling shows them again`() throws {
        let gridNodes = scene.cameraNode.children.compactMap { $0 as? GridNode }
        try #require(gridNodes.count == 2)
        try #require(gridNodes.allSatisfy { !$0.isHidden })

        view.isMetalRendererEnabled = true
        try #require(metalView).renderFrame()
        #expect(gridNodes.allSatisfy { $0.isHidden })

        view.isMetalRendererEnabled = false
        #expect(gridNodes.allSatisfy { !$0.isHidden })
    }

    @Test
    func `drawing with Metal leaves a grid being drawn with the grid tool to SpriteKit`() throws {
        let mapNode = try #require(scene.childNodes(withType: MapNode.self).first)
        let gridNode = try #require(scene.gridNode(for: mapNode))
        gridNode.rect = CGRect(x: 0, y: 0, width: 40, height: 40)

        view.isMetalRendererEnabled = true
        try #require(metalView).renderFrame()

        #expect(!gridNode.isHidden)
        #expect(scene.gridNode()?.isHidden == true)
    }

    @Test
    func `drawing with Metal still updates the scene from the model`() throws {
        view.isMetalRendererEnabled = true
        let metalView = try #require(metalView)
        try metalView.renderFrame()

        let key = try #require(dungeon.tokens.keys.first)
        dungeon.moveTokens([key], by: CGSize(width: 50, height: 0))
        try metalView.renderFrame()

        let tokenNode = try #require(scene.childNodes(withType: TokenNode.self).first)
        #expect(tokenNode.position == CGPoint(x: 75, y: -25))
    }

    @Test
    func `disabling the Metal renderer restores the view and scene`() throws {
        let backgroundColor = scene.backgroundColor

        view.isMetalRendererEnabled = true
        try #require(metalView).renderFrame()
        view.isMetalRendererEnabled = false

        #expect(!view.isMetalRendererEnabled)
        #expect(metalView == nil)
        #expect(!view.isPaused)
        #expect(mapSpriteNode?.isHidden == false)
        #expect(scene.backgroundColor == backgroundColor)
        #expect(scene.scaleMode == .resizeFill)
        #expect(scene.size == view.bounds.size)
    }

    @Test
    func `presenting another scene disables the Metal renderer`() {
        view.isMetalRendererEnabled = true

        view.presentScene(DungeonScene(dungeon: dungeon, role: .dungeonMaster))

        #expect(!view.isMetalRendererEnabled)
        #expect(metalView == nil)
        #expect(!view.isPaused)
    }
}
#endif
