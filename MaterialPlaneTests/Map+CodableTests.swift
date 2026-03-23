//
//  Map+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import MaterialPlane

struct MapCodableTests {
    @Test
    func `init(from:) without grid`() throws {
        let json = """
        {
            "position": [ 10, 20 ],
            "rotation": \(CGFloat.pi / 3),
            "map": "map.jpg"
        }
        """
        let value = try JSONDecoder().decode(Map.self, from: #require(json.data(using: .utf8)))

        #expect(value.position == CGPoint(x: 10, y: 20))
        #expect(value.rotation == .pi / 3)
        #expect(value.grid == nil)

        #expect(value.fileWrapper != nil)
        #expect(value.fileWrapper.filename == "map.jpg")
    }

    @Test
    func `init(from:) with grid`() throws {
        let json = """
        {
            "position": [ 10, 20 ],
            "grid": [
                [ 100, 150 ],
                [ 75, 75 ]
            ],
            "rotation": \(CGFloat.pi / 3),
            "map": "map.jpg"
        }
        """
        let value = try JSONDecoder().decode(Map.self, from: #require(json.data(using: .utf8)))

        #expect(value.grid == CGRect(origin: CGPoint(x: 100, y: 150),
                                     size: .square(75)))
    }

    @Test
    func `encode(to:) decodes as expected`() throws {
        let fileWrapper = FileWrapper(regularFileWithContents: Data())
        fileWrapper.filename = "map.jpg"

        let map = Map(
            position: CGPoint(x: 5, y: 15),
            rotation: .pi / 6,
            grid: CGRect(origin: CGPoint(x: 100, y: 150),
                         size: .square(75)),
            fileWrapper: fileWrapper,
        )

        let data = try JSONEncoder().encode(map)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Map.self, from: data)

        #expect(value.position == map.position)
        #expect(value.rotation == map.rotation)
        #expect(value.grid == map.grid)

        #expect(value.fileWrapper != nil)
        #expect(value.fileWrapper.filename == "map.jpg")

        #expect(jsonSerialization["map"] as? String == "map.jpg")
    }

    @Test
    func `encode(to:) encodes without grid`() throws {
        let fileWrapper = FileWrapper(regularFileWithContents: Data())
        fileWrapper.filename = "map.jpg"

        let map = Map(
            position: CGPoint(x: 5, y: 15),
            fileWrapper: fileWrapper,
        )

        let data = try JSONEncoder().encode(map)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Map.self, from: data)

        #expect(value.grid == nil)

        #expect(jsonSerialization["grid"] == nil)
    }

    @Test
    func `encode(to:) with unsaved FileWrapper`() throws {
        let map = Map(
            position: CGPoint(x: 5, y: 15),
            fileWrapper: FileWrapper(regularFileWithContents: Data()),
        )

        let data = try JSONEncoder().encode(map)
        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = try JSONDecoder().decode(Map.self, from: data)

        #expect(value.fileWrapper == nil)

        #expect(jsonSerialization["map"] == nil)
    }
}
