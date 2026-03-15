//
//  ArrayTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 2/13/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

struct ArrayTests {
    @Test
    func `map returns elements matching the specified type`() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape1, sprite, shape2]

        let shapes = nodes.map(SKShapeNode.self)

        #expect(shapes.count == 2)
        #expect(shapes[0] === shape1)
        #expect(shapes[1] === shape2)
    }

    @Test
    func `map returns empty array when no elements match`() {
        let sprite1 = SKSpriteNode()
        let sprite2 = SKSpriteNode()
        let nodes: [SKNode] = [sprite1, sprite2]

        let shapes = nodes.map(SKShapeNode.self)

        #expect(shapes.isEmpty)
    }

    @Test
    func `map returns all elements when all match the type`() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let nodes: [SKNode] = [shape1, shape2]

        let shapes = nodes.map(SKShapeNode.self)

        #expect(shapes.count == 2)
        #expect(shapes[0] === shape1)
        #expect(shapes[1] === shape2)
    }

    @Test
    func `map works with class inheritance`() {
        let shape = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape, sprite]

        let allNodes = nodes.map(SKNode.self)

        #expect(allNodes.count == 2)
        #expect(allNodes[0] === shape)
        #expect(allNodes[1] === sprite)
    }

    @Test
    func `first returns the first element matching the specified type`() {
        let sprite = SKSpriteNode()
        let shape = SKShapeNode()
        let nodes: [SKNode] = [sprite, shape]

        let first = nodes.first(SKShapeNode.self)

        #expect(first === shape)
    }

    @Test
    func `first returns nil when no elements match`() {
        let sprite1 = SKSpriteNode()
        let sprite2 = SKSpriteNode()
        let nodes: [SKNode] = [sprite1, sprite2]

        let first = nodes.first(SKShapeNode.self)

        #expect(first == nil)
    }

    @Test
    func `first returns the first element when multiple match`() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape1, sprite, shape2]

        let first = nodes.first(SKShapeNode.self)

        #expect(first === shape1)
    }

    @Test
    func `first works with class inheritance`() {
        let shape = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape, sprite]

        let first = nodes.first(SKNode.self)

        #expect(first === shape)
    }
}
