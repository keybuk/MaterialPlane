//
//  SKNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 1/3/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct SKNodeTests {
    private var scene: SKNode!
    private var smaller: SKSpriteNode!
    private var larger: SKSpriteNode!
    private var offset: SKSpriteNode!
    private var rotated: SKSpriteNode!
    private var angled: SKSpriteNode!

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
        offset.anchorPoint = CGPoint(x: 0.25, y: 0.75)
        scene.addChild(offset)

        rotated = SKSpriteNode(color: .yellow, size: CGSize(width: 20, height: 10))
        rotated.position = CGPoint(x: 5, y: 10)
        rotated.zRotation = .pi / 2
        scene.addChild(rotated)

        angled = SKSpriteNode(color: .orange, size: CGSize(width: 20, height: 20))
        angled.position = CGPoint(x: -30, y: -10)
        angled.zRotation = .pi / 4
        scene.addChild(angled)
    }

    // MARK: CGPoint

    // These aren't about testing SpriteKit is working correctly, rather they're about documenting some things about
    // node coordinate systems using the Apple-implemented points.

    @Test
    func `Smaller frame`() {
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

    @Test
    func `Larger frame`() {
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

    @Test
    func `Offset frame`() {
        // Check that the frame includes the anchor point.
        #expect(offset.position == CGPoint(x: -20, y: 15))
        #expect(offset.frame == CGRect(origin: CGPoint(x: -30, y: -75),
                                       size: CGSize(width: 40, height: 120)))

        // Anchor point doesn't change the size.
        #expect(offset.size == offset.frame.size)

        // Converting the zero point of this node to the scene should give us its position too, because its own
        // coordinate system is from the anchor point.
        let point = scene.convert(CGPoint.zero, from: offset)
        #expect(point == offset.position)

        // Converting another point from this node to the scene should be adjusted based on the position of the
        // anchor point.
        #expect(scene.convert(CGPoint(x: 20, y: -40), from: offset) == CGPoint(x: 0, y: -25))
    }

    @Test
    func `Rotated frame`() {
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

    @Test
    func `Angled frame`() {
        // Check that the frame references its rotation, which is the inverse of its size.
        let angledSide: CGFloat = 20 * 2.squareRoot()
        #expect(angled.position == CGPoint(x: -30, y: -10))
        #expect(angled.frame
            .isAlmostEqual(to: CGRect(origin: CGPoint(x: -30 - angledSide / 2, y: -10 - angledSide / 2),
                                      size: CGSize(width: angledSide, height: angledSide)),
                           tolerance: 1e-3))

        // The size property of SKSpiteNote does not reflect its rotation.
        #expect(angled.size == CGSize(width: 20, height: 20))

        // Converting the zero point of this node to the scene should give us its position.
        let point = scene.convert(CGPoint.zero, from: angled)
        #expect(point == angled.position)

        // Converting another point from this node to the scene takes in account the rotation.
        #expect(scene.convert(CGPoint(x: 5, y: 0), from: angled)
            .isAlmostEqual(to: CGPoint(x: -30 + angledSide / 8, y: -10 + angledSide / 8),
                           tolerance: 1e-3))
    }

    // MARK: CGSize

    @Test
    func `convert CGSize with smaller frame`() {
        let smallerSize = CGSize(width: 30, height: 15)
        let sceneSize = CGSize(width: 20, height: 10)

        #expect(scene.convert(smallerSize, from: smaller)
            .isAlmostEqual(to: sceneSize, tolerance: 1e-3))
        #expect(scene.convert(sceneSize, to: smaller)
            .isAlmostEqual(to: smallerSize, tolerance: 1e-3))
    }

    @Test
    func `convert CGSize with larger frame`() {
        let largerSize = CGSize(width: 30, height: 15)
        let sceneSize = CGSize(width: 60, height: 30)

        #expect(scene.convert(largerSize, from: larger)
            .isAlmostEqual(to: sceneSize, tolerance: 1e-3))
        #expect(scene.convert(sceneSize, to: larger)
            .isAlmostEqual(to: largerSize, tolerance: 1e-3))
    }

    @Test
    func `convert CGSize between frames`() {
        let largerSize = CGSize(width: 30, height: 15)
        let smallerSize = CGSize(width: 90, height: 45)

        #expect(smaller.convert(largerSize, from: larger)
            .isAlmostEqual(to: smallerSize, tolerance: 1e-3))
        #expect(smaller.convert(smallerSize, to: larger)
            .isAlmostEqual(to: largerSize, tolerance: 1e-3))
    }

    @Test
    func `convert CGSize with offset frame`() {
        let size = CGSize(width: 30, height: 60)

        #expect(scene.convert(size, from: offset) == size)
        #expect(scene.convert(size, to: offset) == size)
    }

    @Test
    func `convert CGSize with rotated frame`() {
        let size = CGSize(width: 15, height: 5)

        // Rotation shouldn't matter to size.
        #expect(scene.convert(size, from: rotated) == size)
        #expect(scene.convert(size, to: rotated) == size)
    }

    @Test
    func `convert CGSize with angled frame`() {
        let size = CGSize(width: 15, height: 15)

        // Rotation shouldn't matter to size.
        #expect(scene.convert(size, from: angled) == size)
        #expect(scene.convert(size, to: angled) == size)
    }

    // MARK: Project (CGRect)

    @Test
    func `project with smaller frame`() {
        let smallerRect = CGRect(origin: CGPoint(x: 5, y: -5),
                                 size: CGSize(width: 30, height: 15))
        let sceneRect = CGRect(origin: smallerRect.origin * smaller.scale,
                               size: smallerRect.size * smaller.scale)

        var box = scene.project(smallerRect, from: smaller)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, from: smaller),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: sceneRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: sceneRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))

        box = scene.project(sceneRect, to: smaller)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, to: smaller),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: smallerRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: smallerRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))
    }

    @Test
    func `project wit larger frame`() {
        let largerRect = CGRect(origin: CGPoint(x: -10, y: 15),
                                size: CGSize(width: 30, height: 15))
        let sceneRect = CGRect(origin: largerRect.origin * larger.scale,
                               size: largerRect.size * larger.scale)

        var box = scene.project(largerRect, from: larger)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, from: larger),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: sceneRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: sceneRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))

        box = scene.project(sceneRect, to: larger)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, to: larger),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: largerRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: largerRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))
    }

    @Test
    func `project between frames`() {
        let largerRect = CGRect(origin: CGPoint(x: -10, y: 15),
                                size: CGSize(width: 30, height: 15))
        let smallerRect = CGRect(origin: largerRect.origin * larger.scale / smaller.scale,
                                 size: largerRect.size * larger.scale / smaller.scale)

        var box = smaller.project(largerRect, from: larger)
        #expect(box.anchor.isAlmostEqual(to: smaller.convert(CGPoint.zero, from: larger),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: smallerRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: smallerRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))

        box = smaller.project(smallerRect, to: larger)
        #expect(box.anchor.isAlmostEqual(to: smaller.convert(CGPoint.zero, to: larger),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: largerRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: largerRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))
    }

    @Test
    func `project with offset frame`() {
        let offsetRect = CGRect(origin: CGPoint(x: 10, y: -10),
                                size: CGSize(width: 30, height: 60))
        let sceneRect = CGRect(origin: offsetRect.origin * offset.scale,
                               size: offsetRect.size * offset.scale)

        var box = scene.project(offsetRect, from: offset)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, from: offset),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: sceneRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: sceneRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))

        box = scene.project(sceneRect, to: offset)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, to: offset),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: offsetRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: offsetRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: 0, tolerance: 1e-3))
    }

    @Test
    func `project with rotated frame`() {
        let rotatedRect = CGRect(origin: CGPoint(x: -5, y: 5),
                                 size: CGSize(width: 15, height: 5))
        let sceneRect = CGRect(origin: rotatedRect.origin * rotated.scale,
                               size: rotatedRect.size * rotated.scale)

        var box = scene.project(rotatedRect, from: rotated)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, from: rotated),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: sceneRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: sceneRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: rotated.zRotation, tolerance: 1e-3))

        box = scene.project(sceneRect, to: rotated)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, to: rotated),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: rotatedRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: rotatedRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: -rotated.zRotation, tolerance: 1e-3))
    }

    @Test
    func `project with angled frame`() {
        let angledRect = CGRect(origin: CGPoint(x: 5, y: -5),
                                size: CGSize(width: 15, height: 15))
        let sceneRect = CGRect(origin: angledRect.origin * angled.scale,
                               size: angledRect.size * angled.scale)

        var box = scene.project(angledRect, from: angled)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, from: angled),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: sceneRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: sceneRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: angled.zRotation, tolerance: 1e-3))

        box = scene.project(sceneRect, to: angled)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, to: angled),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: angledRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: angledRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: -angled.zRotation, tolerance: 1e-3))
    }

    @Test
    func `project between rotated frame and angled frame`() {
        let rotatedRect = CGRect(origin: CGPoint(x: -5, y: 5),
                                 size: CGSize(width: 15, height: 5))
        let angledRect = CGRect(origin: rotatedRect.origin * rotated.scale / angled.scale,
                                size: rotatedRect.size * rotated.scale / angled.scale)

        var box = angled.project(rotatedRect, from: rotated)
        #expect(box.anchor.isAlmostEqual(to: angled.convert(CGPoint.zero, from: rotated),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: angledRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: angledRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: rotated.zRotation - angled.zRotation, tolerance: 1e-3))

        box = angled.project(angledRect, to: rotated)
        #expect(box.anchor.isAlmostEqual(to: angled.convert(CGPoint.zero, to: rotated),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: rotatedRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: rotatedRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: angled.zRotation - rotated.zRotation, tolerance: 1e-3))
    }

    @Test
    func `project with frame that has scale, offset, and rotation`() {
        let everything = SKSpriteNode(color: .magenta, size: CGSize(width: 25, height: 30))
        everything.position = CGPoint(x: 20, y: 10)
        everything.scale = .square(1 / 5)
        everything.zRotation = .pi / 4 * 3
        everything.anchorPoint = CGPoint(x: 0.25, y: 0.75)
        scene.addChild(everything)

        let everythingRect = CGRect(origin: CGPoint(x: 7.5, y: -5),
                                    size: CGSize(width: 20, height: 10))
        let sceneRect = CGRect(origin: everythingRect.origin * everything.scale,
                               size: everythingRect.size * everything.scale)

        var box = scene.project(everythingRect, from: everything)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, from: everything),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: sceneRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: sceneRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: everything.zRotation, tolerance: 1e-3))

        box = scene.project(sceneRect, to: everything)
        #expect(box.anchor.isAlmostEqual(to: scene.convert(CGPoint.zero, to: everything),
                                         tolerance: 1e-3))
        #expect(box.origin.isAlmostEqual(to: everythingRect.origin, tolerance: 1e-3))
        #expect(box.size.isAlmostEqual(to: everythingRect.size, tolerance: 1e-3))
        #expect(box.zRotation.isAlmostEqual(to: -everything.zRotation, tolerance: 1e-3))
    }
}

@MainActor
struct SKNodeChildrenTests {
    @Test
    func `updateNode(default:) creates the child if none exists`() {
        let node = SKNode()
        let child = node.updateNode(default: SKShapeNode())

        #expect(!node.children.isEmpty)
        #expect(child.parent == node)
    }

    @Test
    func `updateNode(default:creation:) calls the block if none exists`() {
        let node = SKNode()

        var createdChild: SKNode?
        let child = node.updateNode(default: SKShapeNode()) { child in
            createdChild = child
        }

        #expect(createdChild == child)
    }

    @Test
    func `updateNode(default:) returns existing child`() {
        let node = SKNode()
        let shape = SKShapeNode()
        node.addChild(shape)

        let child = node.updateNode(default: SKShapeNode())

        #expect(child == shape)
        #expect(node.children.count == 1)
    }

    @Test
    func `updateNode(default:creation:) does not call the block if child exists`() {
        let node = SKNode()
        let shape = SKShapeNode()
        node.addChild(shape)

        var createdChild: SKNode?
        _ = node.updateNode(default: SKShapeNode()) { child in
            createdChild = child
        }

        #expect(createdChild == nil)
    }

    @Test
    func `updateNode(withName:default:) creates the child if none exists`() {
        let node = SKNode()
        let child = node.updateNode(withName: "Test", default: SKShapeNode())

        #expect(!node.children.isEmpty)
        #expect(child.name == "Test")
        #expect(child.parent == node)
    }

    @Test
    func `updateNode(withName:default:creation:) calls the block if none exists`() {
        let node = SKNode()

        var createdChild: SKNode?
        let child = node.updateNode(withName: "Test", default: SKShapeNode()) { child in
            createdChild = child
        }

        #expect(createdChild == child)
    }

    @Test
    func `updateNode(withName:default:) returns existing child`() {
        let node = SKNode()
        let shape = SKShapeNode()
        shape.name = "Test"
        node.addChild(shape)

        let child = node.updateNode(withName: "Test", default: SKShapeNode())

        #expect(child == shape)
        #expect(node.children.count == 1)
    }

    @Test
    func `updateNode(withName:default:creation:) does not call the block if child exists`() {
        let node = SKNode()
        let shape = SKShapeNode()
        shape.name = "Test"
        node.addChild(shape)

        var createdChild: SKNode?
        _ = node.updateNode(withName: "Test", default: SKShapeNode()) { child in
            createdChild = child
        }

        #expect(createdChild == nil)
    }

    @Test
    func `childNodes(withType:) returns children matching the specified type`() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let sprite = SKSpriteNode()

        let node = SKNode()
        node.addChild(shape1)
        node.addChild(sprite)
        node.addChild(shape2)

        let shapes = node.childNodes(withType: SKShapeNode.self)

        #expect(shapes.count == 2)
        #expect(shapes[0] === shape1)
        #expect(shapes[1] === shape2)
    }

    @Test
    func `childNodes(withType:) returns empty array when no children match`() {
        let sprite1 = SKSpriteNode()
        let sprite2 = SKSpriteNode()

        let node = SKNode()
        node.addChild(sprite1)
        node.addChild(sprite2)

        let shapes = node.childNodes(withType: SKShapeNode.self)

        #expect(shapes.isEmpty)
    }

    @Test
    func `childNodes(withType:) returns all children when all match the type`() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()

        let node = SKNode()
        node.addChild(shape1)
        node.addChild(shape2)

        let shapes = node.childNodes(withType: SKShapeNode.self)

        #expect(shapes.count == 2)
        #expect(shapes[0] === shape1)
        #expect(shapes[1] === shape2)
    }

    @Test
    func `childNodes(withType:) works with class inheritance`() {
        let shape = SKShapeNode()
        let sprite = SKSpriteNode()

        let node = SKNode()
        node.addChild(shape)
        node.addChild(sprite)

        let allNodes = node.childNodes(withType: SKNode.self)

        #expect(allNodes.count == 2)
        #expect(allNodes[0] === shape)
        #expect(allNodes[1] === sprite)
    }

    @Test
    func `childNode(withType:) returns the first child matching the specified type`() {
        let sprite = SKSpriteNode()
        let shape = SKShapeNode()

        let node = SKNode()
        node.addChild(sprite)
        node.addChild(shape)

        let first = node.childNode(withType: SKShapeNode.self)

        #expect(first === shape)
    }

    @Test
    func `childNode(withType:) returns nil when no children match`() {
        let sprite1 = SKSpriteNode()
        let sprite2 = SKSpriteNode()

        let node = SKNode()
        node.addChild(sprite1)
        node.addChild(sprite2)

        let first = node.childNode(withType: SKShapeNode.self)

        #expect(first == nil)
    }

    @Test
    func `childNode(withType:) returns the first child when multiple match`() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let sprite = SKSpriteNode()

        let node = SKNode()
        node.addChild(shape1)
        node.addChild(sprite)
        node.addChild(shape2)

        let first = node.childNode(withType: SKShapeNode.self)

        #expect(first === shape1)
    }

    @Test
    func `childNode(withType:) works with class inheritance`() {
        let shape = SKShapeNode()
        let sprite = SKSpriteNode()

        let node = SKNode()
        node.addChild(shape)
        node.addChild(sprite)

        let first = node.childNode(withType: SKNode.self)

        #expect(first === shape)
    }

    @available(*, deprecated)
    @Test
    func `nodes(at:withType:) returns the nodes of that type at the given position`() {
        let node = SKNode()

        let sprite1 = SKSpriteNode(color: .white, size: .square(10))
        sprite1.position = CGPoint(x: 10, y: 10)
        node.addChild(sprite1)

        let shape1 = SKShapeNode(rect: CGRect(bounds: .square(10)))
        shape1.position = CGPoint(x: 10, y: 10)
        node.addChild(shape1)

        let sprite2 = SKSpriteNode(color: .white, size: .square(10))
        sprite2.position = CGPoint(x: 20, y: 20)
        node.addChild(sprite2)

        let sprite3 = SKSpriteNode(color: .white, size: .square(20))
        sprite3.position = CGPoint(x: 5, y: 5)
        node.addChild(sprite3)

        // Children are visible in the inverse order.
        #expect(node.nodes(at: CGPoint(x: 10, y: 10), withType: SKSpriteNode.self) == [sprite3, sprite1])
    }

    @available(*, deprecated)
    @Test
    func `nodes(at:withType:) returns empty array when none exist`() {
        let node = SKNode()

        let sprite1 = SKSpriteNode(color: .white, size: .square(10))
        sprite1.position = CGPoint(x: 20, y: 20)
        node.addChild(sprite1)

        let shape1 = SKShapeNode(rect: CGRect(bounds: .square(10)))
        shape1.position = CGPoint(x: 10, y: 10)
        node.addChild(shape1)

        let sprite2 = SKSpriteNode(color: .white, size: .square(10))
        sprite2.position = CGPoint(x: 20, y: 20)
        node.addChild(sprite2)

        let sprite3 = SKSpriteNode(color: .white, size: .square(20))
        sprite3.position = CGPoint(x: -5, y: -5)
        node.addChild(sprite3)

        #expect(node.nodes(at: CGPoint(x: 10, y: 10), withType: SKSpriteNode.self).isEmpty)
    }

    @Test
    func `node(at:withType:) returns the first visible node of that type at the given position`() {
        let node = SKNode()

        let sprite1 = SKSpriteNode(color: .white, size: .square(10))
        sprite1.position = CGPoint(x: 10, y: 10)
        node.addChild(sprite1)

        let shape1 = SKShapeNode(rect: CGRect(bounds: .square(10)))
        shape1.position = CGPoint(x: 10, y: 10)
        node.addChild(shape1)

        let sprite2 = SKSpriteNode(color: .white, size: .square(10))
        sprite2.position = CGPoint(x: 10, y: 10)
        node.addChild(sprite2)

        // First visible is the last child.
        #expect(node.node(at: CGPoint(x: 10, y: 10), withType: SKSpriteNode.self) == sprite2)
    }

    @Test
    func `node(at:withType:) returns nil when none exists`() {
        let node = SKNode()

        let sprite1 = SKSpriteNode(color: .white, size: .square(10))
        sprite1.position = CGPoint(x: 20, y: 20)
        node.addChild(sprite1)

        let shape1 = SKShapeNode(rect: CGRect(bounds: .square(10)))
        shape1.position = CGPoint(x: 10, y: 10)
        node.addChild(shape1)

        let sprite2 = SKSpriteNode(color: .white, size: .square(10))
        sprite2.position = CGPoint(x: 20, y: 20)
        node.addChild(sprite2)

        #expect(node.node(at: CGPoint(x: 10, y: 10), withType: SKSpriteNode.self) == nil)
    }
}
