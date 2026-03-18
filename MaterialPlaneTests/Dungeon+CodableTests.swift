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

struct DungeonCodableTests {
    @Test
    func `Decode Dungeon`() throws {
        let id = UUID()
        let tokenIds = [UUID(), UUID()]
        let json = """
        {
            "id": "\(id.uuidString)",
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
            "selectedTokens": [
                "\(tokenIds[0].uuidString)",
                "\(tokenIds[1].uuidString)"
            ]
        }
        """

        let value = try JSONDecoder().decode(Dungeon.self, from: #require(json.data(using: .utf8)))

        #expect(value.id == id)
        #expect(value.gridSize == .square(100))
        #expect(value.selectedTokens == Set(tokenIds))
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
    func `Decode Dungeon without selectedTokens`() throws {
        let id = UUID()
        let json = """
        {
            "id": "\(id.uuidString)",
            "gridSize": [ 100, 100 ]
        }
        """

        let value = try JSONDecoder().decode(Dungeon.self, from: #require(json.data(using: .utf8)))

        #expect(value.selectedTokens == [])
    }

    @Test
    func `Decoded dungeon has empty dictionaries`() throws {
        let id = UUID()
        let json = """
        {
            "id": "\(id.uuidString)",
            "gridSize": [ 100, 100 ]
        }
        """

        let value = try JSONDecoder().decode(Dungeon.self, from: #require(json.data(using: .utf8)))

        #expect(value.maps.isEmpty)
        #expect(value.tokens.isEmpty)
    }

    @Test
    func `Encode Dungeon`() throws {
        let dungeon = Dungeon()
        dungeon.gridSize = .square(75)
        dungeon.camera[.dungeonMaster] = Camera(
            position: CGPoint(x: 50, y: 100),
            scale: .square(2),
            rotation: .pi / 2,
        )
        dungeon.camera[.player] = Camera(
            position: CGPoint(x: 150, y: 200),
            scale: .square(3),
            rotation: .pi / 3,
        )
        dungeon.selectedTokens = [UUID(), UUID()]

        let json = try #require(String(data: JSONEncoder().encode(dungeon), encoding: .utf8))
        let value = try JSONDecoder().decode(Dungeon.self, from: #require(json.data(using: .utf8)))

        #expect(value.id == dungeon.id)
        #expect(value.gridSize == dungeon.gridSize)
        #expect(value.camera == dungeon.camera)
        #expect(value.selectedTokens == dungeon.selectedTokens)
    }

    @Test
    func `Dungeon encoding does not contain maps or tokens`() throws {
        let dungeon = Dungeon()

        let data = try JSONEncoder().encode(dungeon)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["maps"] == nil)
        #expect(json["tokens"] == nil)
    }
}
