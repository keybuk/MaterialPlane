//
//  SelectionNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/24/26.
//

import SnapshotTesting
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct SelectionNodeDrawTests {
    static let backingScaleFactors = [2, 1]

    @Test(arguments: await backingScaleFactors)
    func `draw() renders selection box`(backingScaleFactor: Int) throws {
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

        let selectionNode = try #require(scene.cameraNode.childNode(withType: SelectionNode.self))
        try assertSnapshot(of: #require(view.texture(from: selectionNode)),
                           as: .image,
                           named: "\(backingScaleFactor)x")
    }
}
