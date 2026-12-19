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
    func `cameras.dungeonMaster returns default camera`() {
        let dungeon = Dungeon()
        #expect(dungeon.cameras.dungeonMaster == Camera())
    }

    @Test
    func `cameras.player returns default camera`() {
        let dungeon = Dungeon()
        #expect(dungeon.cameras.player == Camera())
    }

    @Test
    func `cameras[.dungeonMaster] accesses the Dungeon Master camera`() {
        let camera = Camera(position: CGPoint(x: 100, y: 150))
        let dungeon = Dungeon()
        dungeon.cameras[.dungeonMaster] = camera

        #expect(dungeon.cameras[.dungeonMaster] == camera)
        #expect(dungeon.cameras.dungeonMaster == camera)
        #expect(dungeon.cameras.player == Camera())
    }

    @Test
    func `cameras[.player] accesses the Player camera`() {
        let camera = Camera(position: CGPoint(x: 100, y: 150))
        let dungeon = Dungeon()
        dungeon.cameras[.player] = camera

        #expect(dungeon.cameras[.player] == camera)
        #expect(dungeon.cameras.player == camera)
        #expect(dungeon.cameras.dungeonMaster == Camera())
    }

    @Test
    func `cameras.update(_:with:) updates default camera`() {
        let dungeon = Dungeon()
        dungeon.cameras.update(.dungeonMaster) { camera in
            camera.position = CGPoint(x: 100, y: 150)
        }

        #expect(dungeon.cameras.dungeonMaster.position == CGPoint(x: 100, y: 150))
    }

    @Test
    func `cameras.update(_:with:) returns default camera`() {
        let dungeon = Dungeon()
        let oldCamera = dungeon.cameras.update(.dungeonMaster) { camera in
            camera.position = CGPoint(x: 100, y: 150)
        }

        #expect(oldCamera == Camera())
    }

    @Test
    func `cameras.update(_:with:) updates stored camera`() {
        let camera = Camera(position: CGPoint(x: 100, y: 150))
        let dungeon = Dungeon()
        dungeon.cameras.dungeonMaster = camera

        dungeon.cameras.update(.dungeonMaster) { camera in
            camera.rotation = .pi / 4
        }

        #expect(dungeon.cameras.dungeonMaster.position == CGPoint(x: 100, y: 150))
        #expect(dungeon.cameras.dungeonMaster.rotation == .pi / 4)
    }

    @Test
    func `cameras.update(_:with:) returns stored camera`() {
        let camera = Camera(position: CGPoint(x: 100, y: 150))
        let dungeon = Dungeon()
        dungeon.cameras.dungeonMaster = camera

        let oldCamera = dungeon.cameras.update(.dungeonMaster) { camera in
            camera.rotation = .pi / 4
        }

        #expect(oldCamera == camera)
    }
}
