//
//  ArrayTests.swift
//  MaterialPlaneTests
//
//  Created by Claude on 2/13/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

struct ArrayTests {
    @Test("map returns elements matching the specified type")
    func mapReturnsMatchingElements() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape1, sprite, shape2]

        let shapes = nodes.map(SKShapeNode.self)

        #expect(shapes.count == 2)
        #expect(shapes[0] === shape1)
        #expect(shapes[1] === shape2)
    }

    @Test("map returns empty array when no elements match")
    func mapReturnsEmptyArrayWhenNoMatch() {
        let sprite1 = SKSpriteNode()
        let sprite2 = SKSpriteNode()
        let nodes: [SKNode] = [sprite1, sprite2]

        let shapes = nodes.map(SKShapeNode.self)

        #expect(shapes.isEmpty)
    }

    @Test("map returns all elements when all match the type")
    func mapReturnsAllElementsWhenAllMatch() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let nodes: [SKNode] = [shape1, shape2]

        let shapes = nodes.map(SKShapeNode.self)

        #expect(shapes.count == 2)
        #expect(shapes[0] === shape1)
        #expect(shapes[1] === shape2)
    }

    @Test("map works with class inheritance")
    func mapWorksWithInheritance() {
        let shape = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape, sprite]

        let allNodes = nodes.map(SKNode.self)

        #expect(allNodes.count == 2)
        #expect(allNodes[0] === shape)
        #expect(allNodes[1] === sprite)
    }

    @Test("first returns the first element matching the specified type")
    func firstReturnsMatchingElement() {
        let sprite = SKSpriteNode()
        let shape = SKShapeNode()
        let nodes: [SKNode] = [sprite, shape]

        let first = nodes.first(SKShapeNode.self)

        #expect(first === shape)
    }

    @Test("first returns nil when no elements match")
    func firstReturnsNilWhenNoMatch() {
        let sprite1 = SKSpriteNode()
        let sprite2 = SKSpriteNode()
        let nodes: [SKNode] = [sprite1, sprite2]

        let first = nodes.first(SKShapeNode.self)

        #expect(first == nil)
    }

    @Test("first returns the first element when multiple match")
    func firstReturnsFirstWhenMultipleMatch() {
        let shape1 = SKShapeNode()
        let shape2 = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape1, sprite, shape2]

        let first = nodes.first(SKShapeNode.self)

        #expect(first === shape1)
    }

    @Test("first works with class inheritance")
    func firstWorksWithInheritance() {
        let shape = SKShapeNode()
        let sprite = SKSpriteNode()
        let nodes: [SKNode] = [shape, sprite]

        let first = nodes.first(SKNode.self)

        #expect(first === shape)
    }
}
