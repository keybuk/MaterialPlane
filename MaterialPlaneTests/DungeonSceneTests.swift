//
//  DungeonSceneTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/24/26.
//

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
