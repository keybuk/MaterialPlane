//
//  Map+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

struct MapCodableTests {
    @Test
    func `Decoded Map`() throws {
        let id = UUID()
        let json = """
        {
            "id": "\(id.uuidString)",
            "name": "Test Map",
            "contentType": "public.jpeg",
            "position": [ 10, 20 ],
            "scale": [ 3, 3 ],
            "anchorPoint": [ 0.25, 0.75 ],
            "zRotation": \(CGFloat.pi / 3)
        }
        """
        let value = try JSONDecoder().decode(Map.self, from: #require(json.data(using: .utf8)))

        #expect(value.id == id)
        #expect(value.name == "Test Map")
        #expect(value.contentType == .jpeg)
        #expect(value.position == CGPoint(x: 10, y: 20))
        #expect(value.scale == .square(3))
        #expect(value.anchorPoint == CGPoint(x: 0.25, y: 0.75))
        #expect(value.zRotation == .pi / 3)
    }

    @Test
    func `Encode Map`() throws {
        var map = Map(id: UUID(), name: "Test Map", contentType: .jpeg)
        map.position = CGPoint(x: 5, y: 15)
        map.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        map.scale = .square(2)
        map.zRotation = .pi / 6

        let json = try #require(String(data: JSONEncoder().encode(map), encoding: .utf8))
        let value = try JSONDecoder().decode(Map.self, from: #require(json.data(using: .utf8)))

        #expect(value.id == map.id)
        #expect(value.name == map.name)
        #expect(value.contentType == map.contentType)
        #expect(value.position == map.position)
        #expect(value.anchorPoint == map.anchorPoint)
        #expect(value.scale == map.scale)
        #expect(value.zRotation == map.zRotation)
    }

    @Test
    func `contentType is encoded as its identifier string`() throws {
        let map = Map(id: UUID(), name: "Test Map", contentType: .jpeg)

        let data = try JSONEncoder().encode(map)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["contentType"] as? String == UTType.jpeg.identifier)
    }
}
