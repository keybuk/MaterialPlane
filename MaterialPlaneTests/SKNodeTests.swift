//
//  SKNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/3/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

struct SKNodeTests {
    let tolerance: CGFloat = 0.001

    var scene: SKNode!
    var smaller: SKSpriteNode!
    var larger: SKSpriteNode!
    var offset: SKSpriteNode!
    var rotated: SKSpriteNode!

    init() {
        scene = SKNode()

        smaller = SKSpriteNode(color: .blue, size: CGSize(width: 45, height: 30))
        smaller.position = CGPoint(x: 30, y: 5)
        smaller.setScale(2 / 3)
        scene.addChild(smaller)

        larger = SKSpriteNode(color: .red, size: CGSize(width: 40, height: 20))
        larger.position = CGPoint(x: -5, y: 10)
        larger.setScale(2)
        scene.addChild(larger)

        offset = SKSpriteNode(color: .green, size: CGSize(width: 40, height: 120))
        offset.position = CGPoint(x: -20, y: 15)
        offset.setScale(1 / 2)
        offset.anchorPoint = CGPoint(x: 0.25, y: 0.75)
        scene.addChild(offset)

        rotated = SKSpriteNode(color: .yellow, size: CGSize(width: 20, height: 10))
        rotated.position = CGPoint(x: 5, y: 10)
        rotated.zRotation = .pi / 2
        scene.addChild(rotated)
    }

    // MARK: CGPoint

    // These aren't about testing SpriteKit is working correctly, rather they're about documenting some things about
    // node coordinate systems using the Apple-implemented points.

    @Test("Smaller frame")
    func smallerFrame() {
        // Position and frame are in parent coordinates, so the frame size is scales, and since the node anchorPoint
        // is the center, the frame origin is offset by half the scaled size.
        #expect(smaller.position == CGPoint(x: 30, y: 5))
        #expect(smaller.frame == CGRect(origin: CGPoint(x: 15, y: -5),
                                        size: CGSize(width: 30, height: 20)))

        // The size property of SKSpiteNote reflects the size as scaled, not in node coordinates.
        #expect(smaller.size == smaller.frame.size)

        // Converting the zero point of this node to the scene should give us its position.
        #expect(scene.convert(CGPoint.zero, from: smaller) == smaller.position)

        // Converting another point from this node to the scene should be adjusted based on its scale, and relative
        // to its anchor point.
        #expect(scene.convert(CGPoint(x: 15, y: 7.5), from: smaller) == CGPoint(x: 40, y: 10))
    }

    @Test("Larger frame")
    func largerFrame() {
        // Check that the inverse is true when the scale of the node is greater too.
        #expect(larger.position == CGPoint(x: -5, y: 10))
        #expect(larger.frame == CGRect(origin: CGPoint(x: -45, y: -10),
                                       size: CGSize(width: 80, height: 40)))

        // The size property of a scaled up node is scaled up too.
        #expect(larger.size == larger.frame.size)

        // Converting the zero point of this node to the scene should give us its position.
        let point = scene.convert(CGPoint.zero, from: larger)
        #expect(point == larger.position)

        // Converting another point from this node to the scene should be adjusted based on the larger scale.
        #expect(scene.convert(CGPoint(x: -15, y: -7.5), from: larger) == CGPoint(x: -35, y: -5))
    }

    @Test("Offset frame")
    func offsetFrame() {
        // Check that the frame includes both the scale and the anchor point.
        #expect(offset.position == CGPoint(x: -20, y: 15))
        #expect(offset.frame == CGRect(origin: CGPoint(x: -25, y: -30),
                                       size: CGSize(width: 20, height: 60)))

        // Anchor point doesn't change the size.
        #expect(offset.size == offset.frame.size)

        // Converting the zero point of this node to the scene should give us its position too, because its own
        // coordinate system is from the anchor point.
        let point = scene.convert(CGPoint.zero, from: offset)
        #expect(point == offset.position)

        // Converting another point from this node to the scene should be adjusted based on the position of the
        // anchor point, as well as its scale.
        #expect(scene.convert(CGPoint(x: 20, y: -40), from: offset) == CGPoint(x: -10, y: -5))
    }

    @Test("Rotated frame")
    func rotatedFrame() {
        // Check that the frame references its rotation, which is the inverse of its size.
        #expect(rotated.position == CGPoint(x: 5, y: 10))
        #expect(rotated.frame == CGRect(origin: CGPoint(x: 0, y: 0),
                                        size: CGSize(width: 10, height: 20)))

        // The size property of SKSpiteNote does not reflect its rotation, only its scale, so in this case
        // does not match the frame property.
        #expect(rotated.size == CGSize(width: 20, height: 10))

        // Converting the zero point of this node to the scene should give us its position.
        let point = scene.convert(CGPoint.zero, from: rotated)
        #expect(point == rotated.position)

        // Converting another point from this node to the scene takes in account the rotation.
        #expect(scene.convert(CGPoint(x: 5, y: 0), from: rotated) == CGPoint(x: 5, y: 15))
    }

    // MARK: CGRect

    @Test("Convert rect between coordinate systems")
    func convertRect() {
        let smallerRect = CGRect(origin: CGPoint(x: -15, y: -7.5),
                                 size: CGSize(width: 30, height: 15))
        let sceneRect = CGRect(origin: CGPoint(x: 20, y: 0),
                               size: CGSize(width: 20, height: 10))

        #expect(scene.convert(smallerRect, from: smaller)
            .isAlmostEqual(to: sceneRect, tolerance: 0.001))
        #expect(scene.convert(sceneRect, to: smaller)
            .isAlmostEqual(to: smallerRect, tolerance: 0.001))
    }

    // MARK: CGSize

    @Test("Convert size between coordinate systems")
    func convertSize() {
        let smallerSize = CGSize(width: 30, height: 15)
        let sceneSize = CGSize(width: 20, height: 10)

        #expect(scene.convert(smallerSize, from: smaller)
            .isAlmostEqual(to: sceneSize, tolerance: 0.001))
        #expect(scene.convert(sceneSize, to: smaller)
            .isAlmostEqual(to: smallerSize, tolerance: 0.001))
    }
}
