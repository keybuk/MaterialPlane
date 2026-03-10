//
//  Token+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import MaterialPlane

struct TokenCodableTests {
    @Test
    func `Decode Token`() throws {
        let id = UUID()
        let json = """
        {
            "id": "\(id.uuidString)",
            "name": "Test Token",
            "position": [ 10, 20 ],
            "size": [ 50, 75 ],
            "anchorPoint": [ 0.25, 0.75 ],
            "zRotation": \(CGFloat.pi / 3)
        }
        """
        let value = try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.id == id)
        #expect(value.name == "Test Token")
        #expect(value.position == CGPoint(x: 10, y: 20))
        #expect(value.size == CGSize(width: 50, height: 75))
        #expect(value.anchorPoint == CGPoint(x: 0.25, y: 0.75))
        #expect(value.zRotation == .pi / 3)

        #expect(value.creature == nil)
    }

    @Test
    func `Encode Token`() throws {
        var token = Token(id: UUID(), creature: nil, name: "Test Token")
        token.position = CGPoint(x: 5, y: 15)
        token.size = CGSize(width: 50, height: 50)
        token.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        token.zRotation = .pi / 6

        let json = try #require(String(data: JSONEncoder().encode(token), encoding: .utf8))
        let value = try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.id == value.id)
        #expect(value.name == value.name)
        #expect(value.position == value.position)
        #expect(value.size == value.size)
        #expect(value.anchorPoint == value.anchorPoint)
        #expect(value.zRotation == value.zRotation)
    }

    @Test
    func `Token encoding does not contain creature key when creature is nil`() throws {
        let token = Token(id: UUID(), creature: nil, name: "Test Token")

        let data = try JSONEncoder().encode(token)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["creature"] == nil)
    }
}
