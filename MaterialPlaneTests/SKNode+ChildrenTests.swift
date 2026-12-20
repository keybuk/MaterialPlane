//
//  SKNode+ChildrenTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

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
