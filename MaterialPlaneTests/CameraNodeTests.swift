//
//  CameraNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/24/26.
//

import Carbon.HIToolbox.Events
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct CameraNodeKeyEventTests {
    static let movementShortcuts: [(Int, String, CGFloat, CGFloat)] = [
        (kVK_ANSI_W, "W", 0, 1),
        (kVK_ANSI_A, "A", -1, 0),
        (kVK_ANSI_S, "S", 0, -1),
        (kVK_ANSI_D, "D", 1, 0),
    ]

    @Test
    func `acceptsFirstResponder returns true`() {
        let cameraNode = CameraNode()
        #expect(cameraNode.acceptsFirstResponder)
    }

    @Test
    func `keyDown(with:) resets camera to zero position when Home pressed`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        scene.cameraNode.position = CGPoint(x: 100, y: 100)

        try window.keyDownEvent(keyCode: kVK_Home, modifierFlags: [.function])

        #expect(scene.cameraNode.position == .zero)
    }

    @Test(arguments: await movementShortcuts)
    func `Camera moves while key held down`(keyCode: Int, keys: String, dx: CGFloat, dy: CGFloat) throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        var expectedPoint = CGPoint(x: 100, y: 100)
        scene.cameraNode.position = expectedPoint

        // Camera does not move on the initial keyDown event.
        try window.keyDownEvent(keyCode: keyCode, characters: keys)
        #expect(scene.cameraNode.position == expectedPoint)

        // But does move on each call to update().
        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == expectedPoint)

        // keyUp event will stop the movement.
        try window.keyUpEvent(keyCode: keyCode, characters: keys)
        #expect(scene.cameraNode.position == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        #expect(scene.cameraNode.position == expectedPoint)
    }

    @Test(arguments: await movementShortcuts)
    func `Player camera moves while key and control held down`(
        keyCode: Int,
        keys: String,
        dx: CGFloat,
        dy: CGFloat,
    )
        throws
    {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let startingPoint = CGPoint(x: 100, y: 100)
        var expectedPoint = startingPoint
        scene.cameraNode.position = .zero
        dungeon.camera[.player].position = expectedPoint

        // Camera does not move on the initial keyDown event.
        try window.keyDownEvent(keyCode: keyCode, characters: keys, modifierFlags: [.control])
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == expectedPoint)
        #expect(dungeon.camera[.player].pendingPosition == nil)

        // But does move on each call to update().
        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)

        // keyUp event will stop the movement.
        try window.keyUpEvent(keyCode: keyCode, characters: keys, modifierFlags: [.control])
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)
    }

    @Test(arguments: await movementShortcuts)
    func `keyDown(with:) ignores camera movement shortcuts with modifiers`(keyCode: Int,
                                                                           keys: String,
                                                                           dx _: CGFloat,
                                                                           dy _: CGFloat)
        throws
    {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let expectedPoint = CGPoint(x: 100, y: 100)
        scene.cameraNode.position = expectedPoint

        try window.keyDownEvent(keyCode: keyCode, characters: keys, modifierFlags: [.function])
        #expect(scene.cameraNode.position == expectedPoint)

        // Should not move calling update().
        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        #expect(scene.cameraNode.position == expectedPoint)
    }

    @Test(arguments: await movementShortcuts)
    func `flagsChanged(with:) cancels camera movement when modifiers added`(keyCode: Int,
                                                                            keys: String,
                                                                            dx: CGFloat,
                                                                            dy: CGFloat)
        throws
    {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        let startingPoint = CGPoint(x: 100, y: 100)
        var expectedPoint = startingPoint
        scene.cameraNode.position = .zero
        dungeon.camera[.player].position = expectedPoint

        // Camera does not move on the initial keyDown event.
        try window.keyDownEvent(keyCode: keyCode, characters: keys, modifierFlags: [.control])
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == expectedPoint)
        #expect(dungeon.camera[.player].pendingPosition == nil)

        // But does move on the first call to update().
        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)

        // flagsChanged event does not stop the movement if acceptable modifiers added.
        try window.flagsChangedEvent(keyCode: keyCode, characters: keys, modifierFlags: [.capsLock, .control])
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)

        // flagsChanged event does stop the movement if control removed.
        try window.flagsChangedEvent(keyCode: keyCode, characters: keys, modifierFlags: [])
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        #expect(scene.cameraNode.position == .zero)
        #expect(dungeon.camera[.player].position == startingPoint)
        #expect(dungeon.camera[.player].pendingPosition == expectedPoint)
    }

    @Test(arguments: await movementShortcuts)
    func `flagsChanged(with:) cancels player camera movement when modifier removed`(keyCode: Int,
                                                                                    keys: String,
                                                                                    dx: CGFloat,
                                                                                    dy: CGFloat)
        throws
    {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        var expectedPoint = CGPoint(x: 100, y: 100)
        scene.cameraNode.position = expectedPoint

        // Camera does not move on the initial keyDown event.
        try window.keyDownEvent(keyCode: keyCode, characters: keys, modifierFlags: [])
        #expect(scene.cameraNode.position == expectedPoint)

        // But does move on the first call to update().
        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == expectedPoint)

        // flagsChanged event does not stop the movement if acceptable modifiers added.
        try window.flagsChangedEvent(keyCode: keyCode, characters: keys, modifierFlags: [.capsLock])
        #expect(scene.cameraNode.position == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        expectedPoint = CGPoint(x: expectedPoint.x + CameraNode.keyboardPanningSpeed * dx,
                                y: expectedPoint.y + CameraNode.keyboardPanningSpeed * dy)
        #expect(scene.cameraNode.position == expectedPoint)

        // flagsChanged event does stop the movement if other modifiers added.
        try window.flagsChangedEvent(keyCode: keyCode, characters: keys, modifierFlags: [.command])
        #expect(scene.cameraNode.position == expectedPoint)

        scene.cameraNode.update(ProcessInfo.processInfo.systemUptime)
        #expect(scene.cameraNode.position == expectedPoint)
    }
}

@MainActor
struct CameraNodeMouseEventTests {
    @Test
    func `isUserInteractionEnabled returns false when dungeon master`() {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        #expect(scene.cameraNode.isUserInteractionEnabled == false)
    }

    @Test
    func `isUserInteractionEnabled returns true when not dungeon master`() {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .player)
        let view = DungeonSceneView()
        view.presentScene(scene)

        #expect(scene.cameraNode.isUserInteractionEnabled == true)
    }

    @Test
    func `isUserInteractionEnabled returns true when not in scene`() {
        let cameraNode = CameraNode()
        #expect(cameraNode.isUserInteractionEnabled == true)
    }

    @Test
    func `Camera moves by dragging mouse`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .player)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Start in the center of the view.
        try window.mouseDownEvent(at: .zero, relativeTo: .camera)
        #expect(scene.cameraNode.position == .zero)

        // Drag the mouse 10 camera pixels, expect the camera position to move the scene equivalent in the opposite
        // direction.
        try window.mouseDraggedEvent(at: .zero + .square(10), relativeTo: .camera)
        #expect(scene.cameraNode.position.isAlmostEqual(to: .zero - scene.convert(.square(10), from: scene.cameraNode),
                                                        tolerance: Camera.tolerance))

        // Drag the mouse 5 more camera pixels, the camera position movement should reflect the difference from the
        // previous event.
        try window.mouseDraggedEvent(at: .zero + .square(15), relativeTo: .camera)
        #expect(scene.cameraNode.position.isAlmostEqual(to: .zero - scene.convert(.square(15), from: scene.cameraNode),
                                                        tolerance: Camera.tolerance))

        // Release the mouse, position should stay the same.
        try window.mouseDraggedEvent(at: .zero + .square(15), relativeTo: .camera)
        #expect(scene.cameraNode.position.isAlmostEqual(to: .zero - scene.convert(.square(15), from: scene.cameraNode),
                                                        tolerance: Camera.tolerance))
    }

    @Test
    func `mouseCancelled(with:) cancels further camera movement`() throws {
        let dungeon = Dungeon()
        let scene = DungeonScene(dungeon: dungeon, role: .player)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow()
        window.presentView(view)

        // Start in the center of the view.
        try window.mouseDownEvent(at: .zero, relativeTo: .camera)
        #expect(scene.cameraNode.position == .zero)

        // Move the camera.
        try window.mouseDraggedEvent(at: .zero + .square(10), relativeTo: .camera)
        #expect(scene.cameraNode.position.isAlmostEqual(to: .zero - scene.convert(.square(10), from: scene.cameraNode),
                                                        tolerance: Camera.tolerance))

        // Send the mouseCancelled event, the camera should stop moving.
        try window.mouseCancelledEvent(at: .zero + .square(10), relativeTo: .camera)
        #expect(scene.cameraNode.position.isAlmostEqual(to: .zero - scene.convert(.square(10), from: scene.cameraNode),
                                                        tolerance: Camera.tolerance))

        // Drag the mouse 5 more camera pixels, since the event was cancelled, the camera should not move.
        try window.mouseDraggedEvent(at: .zero + .square(15), relativeTo: .camera)
        #expect(scene.cameraNode.position.isAlmostEqual(to: .zero - scene.convert(.square(10), from: scene.cameraNode),
                                                        tolerance: Camera.tolerance))

        // Should not move by mouse up either.
        try window.mouseUpEvent(at: .zero + .square(15), relativeTo: .camera)
        #expect(scene.cameraNode.position.isAlmostEqual(to: .zero - scene.convert(.square(10), from: scene.cameraNode),
                                                        tolerance: Camera.tolerance))
    }
}
