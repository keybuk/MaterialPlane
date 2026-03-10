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
    func `Decoded Camera`() throws {
        let json = """
        {
            "position": [ 3, 7 ],
            "scale": [ 2, 2 ],
            "zRotation": \(CGFloat.pi / 2)
        }
        """
        let value = try JSONDecoder().decode(Camera.self, from: #require(json.data(using: .utf8)))

        #expect(value.position == CGPoint(x: 3, y: 7))
        #expect(value.scale == CGSize(width: 2, height: 2))
        #expect(value.zRotation.isAlmostEqual(to: .pi / 2))
    }

    @Test
    func `Decoded camera has nil pending properties`() throws {
        let json = """
        {
            "position": [ 3, 7 ],
            "scale": [ 2, 2 ],
            "zRotation": \(CGFloat.pi / 2)
        }
        """
        let value = try JSONDecoder().decode(Camera.self, from: #require(json.data(using: .utf8)))

        #expect(value.pendingPosition == nil)
        #expect(value.pendingScale == nil)
        #expect(value.pendingZRotation == nil)
    }

    @Test
    func `Decoded camera has default scene transient properties`() throws {
        let json = """
        {
            "position": [ 3, 7 ],
            "scale": [ 2, 2 ],
            "zRotation": \(CGFloat.pi / 2)
        }
        """
        let value = try JSONDecoder().decode(Camera.self, from: #require(json.data(using: .utf8)))

        #expect(value.fittedPosition == .zero)
        #expect(value.fittedScale == .zero)
        #expect(value.selectedPosition == .zero)
        #expect(value.selectedScale == .zero)
        #expect(value.actualSizeScale == .square(1))
    }

    @Test
    func `Encode Camera`() throws {
        let camera = Camera(
            position: CGPoint(x: 1, y: 2),
            scale: .square(3),
            zRotation: .pi / 4,
        )

        let json = try #require(String(data: JSONEncoder().encode(camera), encoding: .utf8))
        let value = try JSONDecoder().decode(Camera.self, from: #require(json.data(using: .utf8)))

        #expect(value.position == CGPoint(x: 1, y: 2))
        #expect(value.scale == CGSize.square(3))
        #expect(value.zRotation.isAlmostEqual(to: .pi / 4))
    }

    @Test
    func `Camera encoding does not contain transient properties`() throws {
        var camera = Camera(
            position: CGPoint(x: 1, y: 2),
            scale: .square(1),
            zRotation: .pi / 4,
        )

        camera.pendingScale = .square(2)
        camera.pendingPosition = CGPoint(x: 5, y: 5)
        camera.fittedScale = .square(3)
        camera.fittedPosition = CGPoint(x: 10, y: 10)
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 20, y: 20)
        camera.actualSizeScale = .square(2)

        let data = try JSONEncoder().encode(camera)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["pendingPosition"] == nil)
        #expect(json["pendingScale"] == nil)
        #expect(json["pendingZRotation"] == nil)
        #expect(json["fittedPosition"] == nil)
        #expect(json["fittedScale"] == nil)
        #expect(json["selectedPosition"] == nil)
        #expect(json["selectedScale"] == nil)
        #expect(json["actualSizeScale"] == nil)
    }
}
