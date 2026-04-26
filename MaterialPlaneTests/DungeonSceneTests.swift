//
//  DungeonSceneTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/24/26.
//

import Carbon.HIToolbox.Events
import FifthEdition
import OrderedCollections
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonSceneLoadTests {
    @Test
    func `sceneDidLoad creates camera node`() {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        #expect(scene.camera != nil)
        #expect(scene.camera is CameraNode)
    }
}

@MainActor
struct DungeonSceneKeyEventTests {
    static let movementShortcuts: [(Int, CGFloat, CGFloat)] = [
        (kVK_UpArrow, 0, 1),
        (kVK_LeftArrow, -1, 0),
        (kVK_DownArrow, 0, -1),
        (kVK_RightArrow, 1, 0),
    ]

    @Test(arguments: await movementShortcuts)
    func `keyDown(with:) moves selection when arrow keys pressed`(keyCode: Int, dx: CGFloat, dy: CGFloat) throws {
        let dungeon = Dungeon()

        var expectedPosition = CGPoint(x: 100, y: 100)
        let keys = try dungeon.addTokens([
            Token(position: expectedPosition,
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Event with correct modifiers should be handled.
        try window.keyDownEvent(keyCode: keyCode, modifierFlags: [.function, .numericPad])

        expectedPosition = CGPoint(x: expectedPosition.x + dungeon.gridSize.width * dx,
                                   y: expectedPosition.y + dungeon.gridSize.height * dy)
        #expect(dungeon.tokens[keys[0]]?.position == expectedPosition)

        // Event without any modifiers should be handled too.
        try window.keyDownEvent(keyCode: keyCode, modifierFlags: [])

        expectedPosition = CGPoint(x: expectedPosition.x + dungeon.gridSize.width * dx,
                                   y: expectedPosition.y + dungeon.gridSize.height * dy)
        #expect(dungeon.tokens[keys[0]]?.position == expectedPosition)

        // Event with additional modifiers should not be handled.
        try window.keyDownEvent(keyCode: keyCode, modifierFlags: [.function, .numericPad, .command])

        #expect(dungeon.tokens[keys[0]]?.position == expectedPosition)
    }
}

@MainActor
struct DungeonSceneMouseEventTests {
    @Test
    func `Selection moved by dragging mouse within box`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Begin within the selection box.
        try window.mouseDownEvent(at: CGPoint(x: 75, y: 0))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Drag the mouse 50 scene pixels, expect the selected nodes to move the same distance.
        try window.mouseDraggedEvent(at: CGPoint(x: 125, y: 0))

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 175, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, expected the selected nodes to be in the new position, and the dungeon updated.
        try window.mouseUpEvent(at: CGPoint(x: 125, y: 0))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `Selection moves unconstrained by dragging with option`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })

        // Add scene to view, and test events through the view to ensure the scene receives them since we can't
        // otherwise test that directly.
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Begin within the selection box.
        try window.mouseDownEvent(at: CGPoint(x: 75, y: 0), modifierFlags: [.option])

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Drag the mouse 35 scene pixels with ⌥ held down, expect the selected nodes to move the same distance.
        try window.mouseDraggedEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [.option])

        expectedPositions = [
            CGPoint(x: 60, y: 25),
            CGPoint(x: 160, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })

        // Release the mouse with ⌥ held down, expected the selected nodes to be in the new position, and the dungeon
        // updated.
        try window.mouseUpEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [.option])

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })
    }

    @Test
    func `flagsChanged(with:) toggles snapping to grid`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Begin within the selection box.
        try window.mouseDownEvent(at: CGPoint(x: 75, y: 0), modifierFlags: [])

        // Drag the mouse 35 scene pixels, expect the selected nodes to snap to the next grid spot.
        try window.mouseDraggedEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [])

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 175, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })

        // Hold down the ⌥ key, generating a flagsChanged(with:) event, expect the selected nodes to unconstrain
        // from to the grid.
        try window.flagsChangedEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [.option])

        expectedPositions = [
            CGPoint(x: 60, y: 25),
            CGPoint(x: 160, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })

        // Release the ⌥ key again, expect the selected nodes to snap back to the grid.
        try window.flagsChangedEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [])

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 175, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, expect the tokens to remain where they are.
        try window.mouseUpEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [])

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseUp(with:) snaps to grid if option released`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Begin within the selection box.
        try window.mouseDownEvent(at: CGPoint(x: 75, y: 0), modifierFlags: [.option])

        // Drag the mouse 35 scene pixels with ⌥ held down, expect the selected nodes to move the same distance.
        try window.mouseDraggedEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [.option])

        expectedPositions = [
            CGPoint(x: 60, y: 25),
            CGPoint(x: 160, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })

        // Release the ⌥ key, generating a flagsChanged(with:) event, expect the selected nodes to snap to the grid.
        try window.flagsChangedEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [])

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 175, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse without ⌥ held down, expected the selected nodes to remain snapped to the grid.
        try window.mouseUpEvent(at: CGPoint(x: 110, y: 0), modifierFlags: [])

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 175, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseCancelled(with:) cancels selection and returns tokens to their original position`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Begin within the selection box.
        try window.mouseDownEvent(at: CGPoint(x: 75, y: 0))

        // Drag the mouse 50 scene pixels, moving the tokens.
        try window.mouseDraggedEvent(at: CGPoint(x: 125, y: 0))

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 175, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })

        // Cancel the selection, expect the tokens to return to their original positions.
        try window.mouseCancelledEvent(at: CGPoint(x: 125, y: 0))

        expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })

        // Dragging the mouse further should not move the tokens.
        try window.mouseDraggedEvent(at: CGPoint(x: 135, y: 0))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1, tolerance: 1e-3) })

        // Releasing the mouse should not move the tokens either.
        try window.mouseUpEvent(at: CGPoint(x: 125, y: 0))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `Selection snapped to grid based on token mouse dragged from`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 35, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the token that's not snapped to the grid.
        try window.mouseDownEvent(at: CGPoint(x: 50, y: 25))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Drag the mouse 20 scene pixels, which should be enough for it to snap to the next nearest grid square.
        // Expect the other selected node to be moved the same relative distance, unsnapping it from the grid.
        try window.mouseDraggedEvent(at: CGPoint(x: 70, y: 25))

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 165, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, expected the selected nodes to be in the new position, and the dungeon updated.
        try window.mouseUpEvent(at: CGPoint(x: 70, y: 25))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseDragged(with:) ignores a tiny movement`() throws {
        let dungeon = Dungeon()

        let expectedPositions = [
            CGPoint(x: 35, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the token that's not snapped to the grid.
        try window.mouseDownEvent(at: CGPoint(x: 50, y: 25))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Drag the mouse half a pixel, this should leave tokens where they are.
        try window.mouseDraggedEvent(at: CGPoint(x: 49.5, y: 25))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, expected the selected nodes to remain in the same positions.
        try window.mouseUpEvent(at: CGPoint(x: 49.5, y: 25))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseDown(with:) selects token when no selection`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })
        dungeon.select([])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the first token should select it.
        try window.mouseDownEvent(at: CGPoint(x: 35, y: 25))

        #expect(dungeon.selection == [keys[0]])
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Drag the mouse 50 scene pixels, expect the selected node to move the same distance, and the unselected node
        // to remain where it is.
        try window.mouseDraggedEvent(at: CGPoint(x: 85, y: 25))

        expectedPositions = [
            CGPoint(x: 75, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, expected the selected node to be in the new position, and the dungeon updated.
        try window.mouseUpEvent(at: CGPoint(x: 85, y: 25))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseDown(with:) selects token outside of existing selection`() throws {
        let dungeon = Dungeon()

        var expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
            CGPoint(x: -25, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })
        dungeon.select([keys[0], keys[1]])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the last token should select it.
        try window.mouseDownEvent(at: CGPoint(x: -35, y: -25))

        #expect(dungeon.selection == [keys[2]])
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Drag the mouse 50 scene pixels, expect the selected node to move the same distance, and the unselected nodes
        // to remain where they are.
        try window.mouseDraggedEvent(at: CGPoint(x: -85, y: -25))

        expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
            CGPoint(x: -75, y: -25),
        ]
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, expected the selected node to be in the new position, and the dungeon updated.
        try window.mouseUpEvent(at: CGPoint(x: -85, y: -25))

        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseUp(with:) with command adds token to selection`() throws {
        let dungeon = Dungeon()

        let expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
            CGPoint(x: -25, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })
        dungeon.select([keys[0], keys[1]])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the last token, while holding ⌘, should not deselect the existing tokens.
        try window.mouseDownEvent(at: CGPoint(x: -35, y: -25), modifierFlags: [.command])

        #expect(dungeon.selection == [keys[0], keys[1]])
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, adding the token to the selection.
        try window.mouseUpEvent(at: CGPoint(x: -35, y: -25), modifierFlags: [.command])

        #expect(dungeon.selection == [keys[0], keys[1], keys[2]])
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseUp(with:) with shift command removes token from selection`() throws {
        let dungeon = Dungeon()

        let expectedPositions = [
            CGPoint(x: 25, y: 25),
            CGPoint(x: 125, y: -25),
        ]
        let keys = try dungeon.addTokens(expectedPositions.map {
            try Token(position: $0,
                      size: .square(50),
                      fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"]))
        })
        dungeon.select([keys[0], keys[1]])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the first token, while holding ⇧ ⌘, should not deselect the existing tokens.
        try window.mouseDownEvent(at: CGPoint(x: 35, y: 25), modifierFlags: [.shift, .command])

        #expect(dungeon.selection == [keys[0], keys[1]])
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })

        // Release the mouse, removing the token from the selection.
        try window.mouseUpEvent(at: CGPoint(x: 35, y: 25), modifierFlags: [.shift, .command])

        #expect(dungeon.selection == [keys[1]])
        #expect(zip(keys.map { scene.childNode(withName: $0.nodeName)!.position }, expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
        #expect(zip(dungeon.tokens.values.map(\.position), expectedPositions)
            .allSatisfy { $0.0.isAlmostEqual(to: $0.1) })
    }

    @Test
    func `mouseDown(with:) creates SelectNode when no selection`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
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

        // Mouse down on the scene should create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)
    }

    @Test
    func `mouseDown(with:) creates SelectNode outside of selection`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])

        // Add scene to view, and test events through the view to ensure the scene receives them since we can't
        // otherwise test that directly.
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the scene should create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)
    }

    @Test
    func `mouseDown(with:) creates SelectNode inside selection when command held`() throws {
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

        // Mouse down within the selection should still create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: 75, y: 50), modifierFlags: [.command])

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)
    }

    @Test
    func `mouseDown(with:) creates SelectNode on token inside selection when command held`() throws {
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

        // Mouse down on a token within the selection should still create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: 35, y: 50), modifierFlags: [.command])

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)
    }

    @Test
    func `mouseDown(with:) creates SelectNode on token outside selection when command held`() throws {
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

        // Mouse down on the token should still create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: -35, y: -25), modifierFlags: [.command])

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)
    }

    @Test
    func `mouseDraggged(with:) delegated to SelectNode`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
            Token(position: CGPoint(x: 25, y: 25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
            Token(position: CGPoint(x: 125, y: -25),
                  size: .square(50),
                  fileWrapper: FileWrapper(url: Resource["token-goblin-1024", extension: "webp"])),
        ])
        dungeon.select([])

        // Add scene to view, and test events through the view to ensure the scene receives them since we can't
        // otherwise test that directly.
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Mouse down on the scene should create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)

        // Dragging the mouse should be delegated to the SelectNode.
        try window.mouseDraggedEvent(at: CGPoint(x: 75, y: 0))

        // Verify the select node has a frame.
        let selectNode = try #require(scene.cameraNode.childNode(withType: SelectNode.self))
        #expect(selectNode.rect.isAlmostEqual(to: CGRect(origin: CGPoint(x: -25, y: 50),
                                                         size: CGSize(width: 100, height: -50)),
                                              tolerance: 1e-4))
    }

    @Test
    func `mouseUp(with:) removes SelectNode`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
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

        // Mouse down on the scene should create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)

        // Mouse up should remove it.
        try window.mouseUpEvent(at: CGPoint(x: -25, y: 50))

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) == nil)
    }

    @Test
    func `mouseCancelled(with:) removes SelectNode`() throws {
        let dungeon = Dungeon()

        _ = try dungeon.addTokens([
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

        // Mouse down on the scene should create SelectNode.
        try window.mouseDownEvent(at: CGPoint(x: -25, y: 50))

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) != nil)

        // Mouse cancelled should remove it.
        try window.mouseCancelledEvent(at: CGPoint(x: -25, y: 50))

        #expect(scene.cameraNode.childNode(withType: SelectNode.self) == nil)
    }
}
