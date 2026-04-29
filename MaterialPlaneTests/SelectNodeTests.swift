//
//  SelectNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/27/26.
//

import OrderedCollections
import SnapshotTesting
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct SelectNodeDrawTests {
    static let backingScaleFactors = [2, 1]

    @Test(arguments: await backingScaleFactors)
    func `draw() renders select box`(backingScaleFactor: Int) throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: CGFloat(backingScaleFactor))
        window.presentView(view)

        // Create a SelectNode covering the area of the scene containing the tokens.
        let selectNode = scene.cameraNode.updateNode(default: SelectNode())
        selectNode.rect = CGRect(origin: CGPoint(x: -25, y: -50),
                                 size: CGSize(width: 200, height: 100))
        selectNode.draw()

        try assertSnapshot(of: #require(view.texture(from: selectNode)),
                           as: .image,
                           named: "\(backingScaleFactor)x")
    }
}

@MainActor
struct SelectNodeMouseEventTests {
    @Test
    func `mouseDown(with:) records origin of selection`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))

        #expect(selectNode.rect.origin.isAlmostEqual(to: CGPoint(x: -25, y: 50),
                                                     tolerance: 1e-4))
    }

    @Test
    func `mouseDragged(with:) extends select box to new point`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))

        #expect(selectNode.rect.origin.isAlmostEqual(to: CGPoint(x: -25, y: 50),
                                                     tolerance: 1e-4))

        try window.mouseDraggedEvent(at: CGPoint(x: 175, y: -50))

        #expect(selectNode.rect.isAlmostEqual(to: CGRect(origin: CGPoint(x: -25, y: 50),
                                                         size: CGSize(width: 200, height: -100)),
                                              tolerance: 1e-4))
    }

    @Test
    func `mouseDragged(with:) outlines tokens added to box`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover the first token.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))
        try window.mouseDraggedEvent(at: CGPoint(x: 75, y: 0))

        #expect((scene.childNode(withName: keys[0].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)
    }

    @Test
    func `mouseDragged(with:) removes outline from tokens removed from box`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover both tokens.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))
        try window.mouseDraggedEvent(at: CGPoint(x: 175, y: -50))

        #expect((scene.childNode(withName: keys[0].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)
        #expect((scene.childNode(withName: keys[1].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)

        // Drag back to deselect the second token, make sure the outlines are as expected.
        try window.mouseDraggedEvent(at: CGPoint(x: 75, y: 0))

        #expect((scene.childNode(withName: keys[0].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)
        #expect((scene.childNode(withName: keys[1].nodeName) as? TokenNode)?.outlineColor == .clear)
    }

    @Test
    func `mouseUp(with:) selects tokens within box`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])
        dungeon.select([])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover both tokens.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))
        try window.mouseDraggedEvent(at: CGPoint(x: 175, y: -50))
        try window.mouseUpEvent(at: CGPoint(x: 175, y: -50))

        #expect(selectNode.keys.isEqualSet(to: [keys[0], keys[1]]))
        #expect(dungeon.selection.isEqualSet(to: [keys[0], keys[1]]))
    }

    @Test
    func `mouseUp(with:) replaces selection with tokens within box`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: -25, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),

        ])
        dungeon.select([keys[0], keys[1]])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover the extra token.
        try window.mouseDownEvent(at: CGPoint(x: -75, y: 0))
        try window.mouseDraggedEvent(at: CGPoint(x: 25, y: -50))
        try window.mouseUpEvent(at: CGPoint(x: 25, y: -50))

        #expect(selectNode.keys.isEqualSet(to: [keys[2]]))
        #expect(dungeon.selection.isEqualSet(to: [keys[2]]))
    }

    @Test
    func `mouseUp(with:) adds to selection when command held`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: -25, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),

        ])
        dungeon.select([keys[0], keys[1]])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover the extra token.
        try window.mouseDownEvent(at: CGPoint(x: -75, y: 0), modifierFlags: [.command])
        try window.mouseDraggedEvent(at: CGPoint(x: 25, y: -50), modifierFlags: [.command])
        try window.mouseUpEvent(at: CGPoint(x: 25, y: -50), modifierFlags: [.command])

        // Only the added node is covered by the select box, but all nodes should be in the selection.
        #expect(selectNode.keys.isEqualSet(to: [keys[2]]))
        #expect(dungeon.selection.isEqualSet(to: [keys[0], keys[1], keys[2]]))
    }

    @Test
    func `mouseUp(with:) removes from selection when shift command held`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),

        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover the second token.
        try window.mouseDownEvent(at: CGPoint(x: 100, y: 0), modifierFlags: [.shift, .command])
        try window.mouseDraggedEvent(at: CGPoint(x: 150, y: -50), modifierFlags: [.shift, .command])
        try window.mouseUpEvent(at: CGPoint(x: 150, y: -50), modifierFlags: [.shift, .command])

        // Only the removed node is covered by the select box, with the remaining node expected to be in the selection.
        #expect(selectNode.keys.isEqualSet(to: [keys[1]]))
        #expect(dungeon.selection.isEqualSet(to: [keys[0]]))
    }

    @Test
    func `mouseUp(with:) selects nothing if box is empty`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Click without dragging outside anything.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))
        try window.mouseUpEvent(at: CGPoint(x: -25, y: 50))

        #expect(selectNode.keys.isEmpty)
        #expect(dungeon.selection.isEmpty)
    }

    @Test
    func `mouseUp(with:) selects token at origin if never dragged`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Click on first token without dragging.
        try window.mouseDownEvent(at: CGPoint(x: 35, y: 25))
        try window.mouseUpEvent(at: CGPoint(x: 35, y: 25))

        #expect(selectNode.keys.isEqualSet(to: [keys[0]]))
        #expect(dungeon.selection.isEqualSet(to: [keys[0]]))
    }

    @Test
    func `mouseUp(with:) selects token at origin if dragged less then a pixel`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Click on first token and drag a tiny amount.
        try window.mouseDownEvent(at: CGPoint(x: 35, y: 25))
        try window.mouseDraggedEvent(at: CGPoint(x: 34.5, y: 25))
        try window.mouseUpEvent(at: CGPoint(x: 34.5, y: 25))

        #expect(selectNode.keys.isEqualSet(to: [keys[0]]))
        #expect(dungeon.selection.isEqualSet(to: [keys[0]]))
    }

    @Test
    func `mouseUp(with:) removes outline from tokens`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover both tokens.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))
        try window.mouseDraggedEvent(at: CGPoint(x: 175, y: -50))

        #expect((scene.childNode(withName: keys[0].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)
        #expect((scene.childNode(withName: keys[1].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)

        // Make sure mouse up removes the outlines again.
        try window.mouseUpEvent(at: CGPoint(x: 175, y: -50))

        #expect((scene.childNode(withName: keys[0].nodeName) as? TokenNode)?.outlineColor == .clear)
        #expect((scene.childNode(withName: keys[1].nodeName) as? TokenNode)?.outlineColor == .clear)
    }

    @Test
    func `mouseCancelled(with:) removes outline from tokens`() throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let selectNode = scene.cameraNode.updateNode(default: SelectNode())

        // Drag to cover both tokens.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))
        try window.mouseDraggedEvent(at: CGPoint(x: 175, y: -50))

        #expect((scene.childNode(withName: keys[0].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)
        #expect((scene.childNode(withName: keys[1].nodeName) as? TokenNode)?.outlineColor == selectNode.strokeColor)

        // Make sure mouse cancelled removes the outlines again.
        try window.mouseCancelledEvent(at: CGPoint(x: 175, y: -50))

        #expect((scene.childNode(withName: keys[0].nodeName) as? TokenNode)?.outlineColor == .clear)
        #expect((scene.childNode(withName: keys[1].nodeName) as? TokenNode)?.outlineColor == .clear)
    }
}
