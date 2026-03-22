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
        let json = """
        {
            "name": "Test Token",
            "position": [ 10, 20 ],
            "size": [ 50, 75 ],
            "anchorPoint": [ 0.25, 0.75 ],
            "zRotation": \(CGFloat.pi / 3)
        }
        """
        let value = try JSONDecoder().decode(Token.self, from: #require(json.data(using: .utf8)))

        #expect(value.name == "Test Token")
        #expect(value.position == CGPoint(x: 10, y: 20))
        #expect(value.size == CGSize(width: 50, height: 75))
        #expect(value.anchorPoint == CGPoint(x: 0.25, y: 0.75))
        #expect(value.zRotation == .pi / 3)

        #expect(value.creature == nil)
    }

    @Test
    func `Encode Token`() throws {
        let token = Token(
            name: "Test Token",
            position: CGPoint(x: 5, y: 15),
            size: CGSize(width: 50, height: 50),
            anchorPoint: CGPoint(x: 0.5, y: 0.5),
            zRotation: .pi / 6,
        )

        let data = try JSONEncoder().encode(token)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Token.self, from: data)

        #expect(value.name == value.name)
        #expect(value.position == value.position)
        #expect(value.size == value.size)
        #expect(value.anchorPoint == value.anchorPoint)
        #expect(value.zRotation == value.zRotation)

        #expect(jsonSerialization["creature"] == nil)
    }
}
