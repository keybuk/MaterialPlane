//
//  Dungeon+CamerasTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonCameraTests {
    @Test
    func `camera[.dungeonMaster] returns default camera`() {
        let dungeon = Dungeon()
        #expect(dungeon.camera[.dungeonMaster] == Camera())
    }

    @Test
    func `camera[.player] returns default camera`() {
        let dungeon = Dungeon()
        #expect(dungeon.camera[.player] == Camera())
    }

    @Test
    func `camera[] returns stored camera`() {
        let camera = Camera(position: CGPoint(x: 100, y: 150))
        let dungeon = Dungeon()
        dungeon.camera[.dungeonMaster] = camera

        #expect(dungeon.camera[.dungeonMaster] == camera)
    }

    @Test
    func `camera.update(_:with:) updates default camera`() {
        let dungeon = Dungeon()
        dungeon.camera.update(.dungeonMaster) { camera in
            camera.position = CGPoint(x: 100, y: 150)
        }

        #expect(dungeon.camera[.dungeonMaster].position == CGPoint(x: 100, y: 150))
    }

    @Test
    func `camera.update(_:with:) returns nil for default camera`() {
        let dungeon = Dungeon()
        let oldCamera = dungeon.camera.update(.dungeonMaster) { camera in
            camera.position = CGPoint(x: 100, y: 150)
        }

        #expect(oldCamera == nil)
    }

    @Test
    func `camera.update(_:with:) updates stored camera`() {
        let camera = Camera(position: CGPoint(x: 100, y: 150))
        let dungeon = Dungeon()
        dungeon.camera[.dungeonMaster] = camera

        dungeon.camera.update(.dungeonMaster) { camera in
            camera.rotation = .pi / 4
        }

        #expect(dungeon.camera[.dungeonMaster].position == CGPoint(x: 100, y: 150))
        #expect(dungeon.camera[.dungeonMaster].rotation == .pi / 4)
    }

    @Test
    func `camera.update(_:with:) returns stored camera`() {
        let camera = Camera(position: CGPoint(x: 100, y: 150))
        let dungeon = Dungeon()
        dungeon.camera[.dungeonMaster] = camera

        let oldCamera = dungeon.camera.update(.dungeonMaster) { camera in
            camera.rotation = .pi / 4
        }

        #expect(oldCamera == camera)
    }
}
