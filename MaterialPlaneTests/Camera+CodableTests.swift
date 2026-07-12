//
//  Camera+CodableTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import FifthEdition
import Foundation
import Testing
@testable import MaterialPlane

struct CameraCodableTests {
    @Test
    func `init(from:)`() throws {
        let json = """
        {
            "position": [ 100, 150 ],
            "scale": [ 2, 2 ],
            "rotation": \(CGFloat.pi / 2)
        }
        """
        let value = try JSONDecoder().decode(Camera.self, from: #require(json.data(using: .utf8)))

        #expect(value.position == CGPoint(x: 100, y: 150))
        #expect(value.scale == CGSize(width: 2, height: 2))
        #expect(value.rotation.isAlmostEqual(to: .pi / 2))
    }

    @Test
    func `init(from:) sets nil pending properties`() throws {
        let json = """
        {
            "position": [ 100, 150 ],
            "scale": [ 2, 2 ],
            "rotation": \(CGFloat.pi / 2)
        }
        """
        let value = try JSONDecoder().decode(Camera.self, from: #require(json.data(using: .utf8)))

        #expect(value.pendingPosition == nil)
        #expect(value.pendingScale == nil)
        #expect(value.pendingRotation == nil)
    }

    @Test
    func `init(from:) sets default scene transient properties`() throws {
        let json = """
        {
            "position": [ 100, 150 ],
            "scale": [ 2, 2 ],
            "rotation": \(CGFloat.pi / 2)
        }
        """
        let value = try JSONDecoder().decode(Camera.self, from: #require(json.data(using: .utf8)))

        #expect(value.size == .zero)
        #expect(value.fittedPosition == .zero)
        #expect(value.fittedScale == .zero)
        #expect(value.selectedPosition == .zero)
        #expect(value.selectedScale == .zero)
        #expect(value.actualSizeScale == .square(1))
    }

    @Test
    func `encode(to:) decodes as expected`() throws {
        let camera = Camera(position: CGPoint(x: 100, y: 150),
                            scale: .square(3),
                            rotation: .pi / 4)

        let value = try JSONDecoder().decode(Camera.self, from: JSONEncoder().encode(camera))

        #expect(value.position == camera.position)
        #expect(value.scale == camera.scale)
        #expect(value.rotation.isAlmostEqual(to: camera.rotation))
    }

    @Test
    func `encode(to:) does not encode transient properties`() throws {
        var camera = Camera(position: CGPoint(x: 100, y: 150),
                            scale: .square(1),
                            rotation: .pi / 4)

        camera.size = CGSize(width: 640, height: 480)
        camera.pendingScale = .square(2)
        camera.pendingPosition = CGPoint(x: 50, y: 50)
        camera.fittedScale = .square(3)
        camera.fittedPosition = CGPoint(x: 100, y: 100)
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 200, y: 200)
        camera.actualSizeScale = .square(2)

        let jsonSerialization = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(camera)) as? [
            String: Any
        ])

        #expect(jsonSerialization["size"] == nil)
        #expect(jsonSerialization["pendingPosition"] == nil)
        #expect(jsonSerialization["pendingScale"] == nil)
        #expect(jsonSerialization["fittedPosition"] == nil)
        #expect(jsonSerialization["fittedScale"] == nil)
        #expect(jsonSerialization["selectedPosition"] == nil)
        #expect(jsonSerialization["selectedScale"] == nil)
        #expect(jsonSerialization["actualSizeScale"] == nil)
    }
}
