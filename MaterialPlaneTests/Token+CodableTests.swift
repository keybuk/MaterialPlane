//
//  Token+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import FifthEdition
import Foundation
import SwiftData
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
        #expect(try #require(value.asset).name == "token.png")
        #expect(try #require(value.asset).url == nil)
    }

    @Test
    func `init(from:) with Creature`() throws {
        let json = """
        {
            "position": [ 0, 0 ],
            "size": [ 50, 50 ],
            "rotation": 0,
            "token": "Goblin Bailiff.webp",
            "creature": {
                "name": "Goblin Bailiff",
                "source": "TEST"
            }
        }
        """
        let value = try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.creature != nil)
        #expect(value.creature?.name == "Goblin Bailiff")
        #expect(value.creature?.source == "TEST")
    }

    @MainActor
    @Test
    func `init(from:) with Creature that can't be decoded replaces it`() async throws {
        let json = """
        {
            "position": [ 0, 0 ],
            "size": [ 50, 50 ],
            "rotation": 0,
            "token": "Goblin Bailiff.webp",
            "creature": {
                "name": "Goblin Bailiff",
                "source": "XMF",
                "action": [ { "name": "Clipboard", "entries": [ {} ] } ]
            }
        }
        """
        let decoder = JSONDecoder()
        decoder.userInfo[.modelContainer] = try await PreviewLibrary.makeSharedContext()
        let value = try decoder.decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.creature == Creature.preview("Goblin Bailiff", source: "XMF"))
    }

    @Test
    func `init(from:) with Creature that can't be decoded and no model container`() {
        let json = """
        {
            "position": [ 0, 0 ],
            "size": [ 50, 50 ],
            "rotation": 0,
            "token": "Goblin Bailiff.webp",
            "creature": {
                "name": "Goblin Bailiff",
                "source": "XMF",
                "action": [ { "name": "Clipboard", "entries": [ {} ] } ]
            }
        }
        """
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))
        }
    }

    @Test
    func `init(from:) with Creature that can't be decoded and whose source isn't imported`() throws {
        let json = """
        {
            "position": [ 0, 0 ],
            "size": [ 50, 50 ],
            "rotation": 0,
            "token": "Goblin Bailiff.webp",
            "creature": {
                "name": "Goblin Bailiff",
                "source": "XMF",
                "action": [ { "name": "Clipboard", "entries": [ {} ] } ]
            }
        }
        """
        let decoder = JSONDecoder()
        decoder.userInfo[.modelContainer] = try ModelContainer(
            for: OriginIndex.self,
            SourceIndex.self,
            EntityIndex.self,
            MapIndex.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true),
        )
        let error = #expect(throws: Token.CreatureError.self) {
            try decoder.decode(Token.self, from: #require(json.data(using: .utf8)))
        }
        guard case .notImported(source: "XMF")? = error else {
            Issue.record("\(String(describing: error)) doesn't name the source to import")
            return
        }
    }

    @MainActor
    @Test
    func `init(from:) with Creature that can't be decoded and isn't in its imported source`() async throws {
        let json = """
        {
            "position": [ 0, 0 ],
            "size": [ 50, 50 ],
            "rotation": 0,
            "token": "Goblin Bailiff.webp",
            "creature": {
                "name": "Goblin Bailiff Champion",
                "source": "XMF",
                "action": [ { "name": "Clipboard", "entries": [ {} ] } ]
            }
        }
        """
        let decoder = JSONDecoder()
        decoder.userInfo[.modelContainer] = try await PreviewLibrary.makeSharedContext()
        let error = #expect(throws: Token.CreatureError.self) {
            try decoder.decode(Token.self, from: #require(json.data(using: .utf8)))
        }
        guard case .missing(name: "Goblin Bailiff Champion", source: "XMF")? = error else {
            Issue.record("\(String(describing: error)) doesn't name the creature that is missing")
            return
        }
    }

    @Test
    func `encode(to:) decodes as expected`() throws {
        let token = Token(
            position: CGPoint(x: 5, y: 15),
            size: CGSize(width: 50, height: 50),
            rotation: .pi / 6,
            asset: .url(URL(filePath: "/tmp/original/token.png")),
        )

        let data = try JSONEncoder().encode(token)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Token.self, from: data)

        #expect(value.position == value.position)
        #expect(value.size == value.size)
        #expect(value.rotation == value.rotation)

        // Only the name of the file is saved.
        #expect(value.asset == .filename("token.png"))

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
                name: "Goblin Bailiff",
                source: "TEST",
            ),
            asset: .filename("Goblin Bailiff.webp"),
        )

        let data = try JSONEncoder().encode(token)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Token.self, from: data)

        #expect(value.creature != nil)
        #expect(value.creature?.name == "Goblin Bailiff")
        #expect(value.creature?.source == "TEST")

        #expect(jsonSerialization["creature"] != nil)
    }
}
