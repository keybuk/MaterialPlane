//
//  Dungeon+StateTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import OrderedCollections
import Testing
@testable import MaterialPlane

@MainActor
struct DungeonInitStateTests {
    @Test
    func `init() sets default gridSize`() {
        let dungeon = Dungeon()
        #expect(dungeon.gridSize == .square(50))
    }

    @Test
    func `init() sets default cameras`() {
        let dungeon = Dungeon()
        #expect(dungeon.camera[.dungeonMaster] == Camera())
        #expect(dungeon.camera[.player] == Camera())
    }

    @Test
    func `init() sets empty selection`() {
        let dungeon = Dungeon()
        #expect(dungeon.selection.isEmpty)
    }
}

struct DungeonStateCodableTests {
    @Test
    func `init(from:)`() throws {
        let keys: OrderedSet<Dungeon.Key> = [Dungeon.Key(), Dungeon.Key()]
        let json = """
        {
            "gridSize": [ 100, 100 ],
            "camera": {
                "dungeonMaster": {
                    "position": [ 50, 100 ],
                    "scale": [ 2, 2 ],
                    "rotation": \(CGFloat.pi / 2)
                },
                "player": {
                    "position": [ 150, 200 ],
                    "scale": [ 3, 3 ],
                    "rotation": \(CGFloat.pi / 3)
                }
            },
            "selection": [
                "\(keys[0].uuidString)",
                "\(keys[1].uuidString)"
            ]
        }
        """

        let value = try JSONDecoder().decode(Dungeon.State.self, from: #require(json.data(using: .utf8)))

        #expect(value.gridSize == .square(100))
        #expect(value.selection == keys)
        #expect(value.camera[.dungeonMaster] == Camera(
            position: CGPoint(x: 50, y: 100),
            scale: .square(2),
            rotation: .pi / 2,
        ))
        #expect(value.camera[.player] == Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        ))
    }

    @Test
    func `init(from:) without initiativeOrder`() throws {
        let json = """
        {
            "gridSize": [ 100, 100 ],
            "camera": {
                "dungeonMaster": { "position": [ 0, 0 ], "scale": [ 1, 1 ], "rotation": 0 },
                "player": { "position": [ 0, 0 ], "scale": [ 1, 1 ], "rotation": 0 }
            },
            "selection": []
        }
        """

        let value = try JSONDecoder().decode(Dungeon.State.self, from: #require(json.data(using: .utf8)))

        #expect(value.initiativeOrder.isEmpty)
    }

    @Test
    func `encode(to:) decodes as expected`() throws {
        var state = Dungeon.State()
        state.gridSize = .square(75)
        state.camera[.dungeonMaster] = Camera(
            position: CGPoint(x: 50, y: 100),
            scale: .square(2),
            rotation: .pi / 2,
        )
        state.camera[.player] = Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        )
        state.selection = [UUID(), UUID()]
        state.initiativeOrder = [UUID(), UUID()]

        let data = try JSONEncoder().encode(state)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Dungeon.State.self, from: data)

        #expect(value.gridSize == state.gridSize)
        #expect(value.camera[.dungeonMaster] == state.camera[.dungeonMaster])
        #expect(value.camera[.player] == state.camera[.player])
        #expect(value.selection == state.selection)

        #expect(value.initiativeOrder == state.initiativeOrder)

        #expect(Set(jsonSerialization.keys) == ["gridSize", "camera", "selection", "initiativeOrder"])
    }
}

@MainActor
struct DungeonStateTests {
    @Test
    func `state gets the values of the dungeon`() {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.camera[.player] = Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        )
        dungeon.selection = [UUID(), UUID()]

        let state = dungeon.state

        #expect(state.gridSize == dungeon.gridSize)
        #expect(state.camera[.dungeonMaster] == dungeon.camera[.dungeonMaster])
        #expect(state.camera[.player] == dungeon.camera[.player])
        #expect(state.selection == dungeon.selection)
    }

    @Test
    func `state sets the values of the dungeon`() {
        var state = Dungeon.State()
        state.gridSize = .square(75)
        state.camera[.player] = Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        )
        state.selection = [UUID(), UUID()]

        let dungeon = Dungeon()
        dungeon.state = state

        #expect(dungeon.gridSize == state.gridSize)
        #expect(dungeon.camera[.dungeonMaster] == Camera())
        #expect(dungeon.camera[.player] == state.camera[.player])
        #expect(dungeon.selection == state.selection)
    }
}
