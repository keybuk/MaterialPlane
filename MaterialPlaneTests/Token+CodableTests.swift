//
//  Token+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct TokenCodableTests {
    @Test
    func `init(from:) without Creature`() throws {
        let json = """
        {
            "position": [ 10, 20 ],
            "size": [ 50, 75 ],
            "rotation": \(CGFloat.pi / 3),
            "token": "token.png"
        }
        """
        let value = try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.position == CGPoint(x: 10, y: 20))
        #expect(value.size == CGSize(width: 50, height: 75))
        #expect(value.rotation == .pi / 3)

        #expect(value.creature == nil)

        #expect(value.asset != nil)
        #expect(value.asset.filename == "token.png")
        #expect(value.asset.source == nil)
    }

    @Test
    func `init(from:) with Creature`() throws {
        let json = """
        {
            "position": [ 0, 0 ],
            "size": [ 50, 50 ],
            "rotation": 0,
            "token": "Goblin Warrior.webp",
            "creature": {
                "name": "Goblin Warrior",
                "source": "TEST"
            }
        }
        """
        let value = try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.creature != nil)
        #expect(value.creature?.name == "Goblin Warrior")
        #expect(value.creature?.source == "TEST")
    }

    @Test
    func `encode(to:) decodes as expected`() throws {
        let token = Token(
            position: CGPoint(x: 5, y: 15),
            size: CGSize(width: 50, height: 50),
            rotation: .pi / 6,
            asset: Asset(filename: "token.png", source: URL(filePath: "/tmp/original.png")),
        )

        let data = try JSONEncoder().encode(token)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Token.self, from: data)

        #expect(value.position == value.position)
        #expect(value.size == value.size)
        #expect(value.rotation == value.rotation)

        // Only the filename is saved.
        #expect(value.asset != nil)
        #expect(value.asset.filename == "token.png")
        #expect(value.asset.source == nil)

        #expect(jsonSerialization["creature"] == nil)
        #expect(jsonSerialization["token"] as? String == "token.png")
    }

    @Test
    func `encode(to:) without Asset`() throws {
        let token = Token(
            position: CGPoint(x: 5, y: 15),
            size: CGSize(width: 50, height: 50),
            rotation: .pi / 6,
        )

        let data = try JSONEncoder().encode(token)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Token.self, from: data)

        #expect(value.asset == nil)

        #expect(jsonSerialization["token"] == nil)
    }

    @Test
    func `encode(to:) with Creature`() throws {
        let token = Token(
            size: .square(50),
            creature: Creature(
                name: "Goblin Warrior",
                source: "TEST",
            ),
            asset: Asset(filename: "Goblin Warrior.webp"),
        )

        let data = try JSONEncoder().encode(token)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Token.self, from: data)

        #expect(value.creature != nil)
        #expect(value.creature?.name == "Goblin Warrior")
        #expect(value.creature?.source == "TEST")

        #expect(jsonSerialization["creature"] != nil)
    }

    @Test
    func `encode(to:) with initiative and hit points`() throws {
        let token = Token(
            initiative: 14,
            hitPoints: Token.HitPoints(current: 3, maximum: 11),
            asset: Asset(filename: "token.png"),
        )

        let data = try JSONEncoder().encode(token)
        let value = try JSONDecoder().decode(Token.self, from: data)

        #expect(value.initiative == 14)
        #expect(value.hitPoints == Token.HitPoints(current: 3, maximum: 11))
    }

    @Test
    func `init(from:) without initiative and hit points`() throws {
        let json = """
        {
            "position": [ 0, 0 ],
            "size": [ 50, 50 ],
            "rotation": 0,
            "token": "token.png"
        }
        """
        let value = try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.initiative == nil)
        #expect(value.hitPoints == nil)
    }
}
