//
//  Dungeon+CodableTests.swift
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
struct DungeonCodableTests {
    @Test
    func `init(from:)`() throws {
        let keys: OrderedSet<Dungeon.Key> = [Dungeon.Key(), Dungeon.Key()]
        let json = """
        {
            "gridSize": [ 100, 100 ],
            "selection": [
                "\(keys[0].uuidString)",
                "\(keys[1].uuidString)"
            ]
        }
        """

        let value = try JSONDecoder().decode(Dungeon.self, from: #require(json.data(using: .utf8)))

        #expect(value.gridSize == .square(100))
        #expect(value.selection == keys)

        // The cameras, maps and tokens aren't part of the JSON.
        #expect(value.cameras.dungeonMaster == Camera())
        #expect(value.cameras.player == Camera())
        #expect(value.maps.isEmpty)
        #expect(value.tokens.isEmpty)
    }

    @Test
    func `init(from:) decodes cameras of the old format`() throws {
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

        let value = try JSONDecoder().decode(Dungeon.self, from: #require(json.data(using: .utf8)))

        #expect(value.gridSize == .square(100))
        #expect(value.selection == keys)
        #expect(value.cameras.dungeonMaster == Camera(
            position: CGPoint(x: 50, y: 100),
            scale: .square(2),
            rotation: .pi / 2,
        ))
        #expect(value.cameras.player == Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        ))

        #expect(value.maps.isEmpty)
        #expect(value.tokens.isEmpty)
    }

    @Test
    func `encode(to:) decodes as expected`() throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.cameras.dungeonMaster = Camera(
            position: CGPoint(x: 50, y: 100),
            scale: .square(2),
            rotation: .pi / 2,
        )
        dungeon.cameras.player = Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        )
        dungeon.selection = [UUID(), UUID()]

        let data = try JSONEncoder().encode(dungeon)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Dungeon.self, from: data)

        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.selection == dungeon.selection)

        // The cameras are saved in a file of their own.
        #expect(value.cameras.dungeonMaster == Camera())
        #expect(value.cameras.player == Camera())

        #expect(jsonSerialization["camera"] == nil)
        #expect(jsonSerialization["maps"] == nil)
        #expect(jsonSerialization["tokens"] == nil)
    }
}
