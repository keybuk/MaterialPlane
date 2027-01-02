//
//  TokenNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/22/26.
//

import ExpectToEventuallyEqual
import OrderedCollections
import SnapshotTesting
import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct TokenNodeBoundsTests {
    @Test
    func `bounds returns SpriteNode size`() throws {
        let token = try Token(
            position: CGPoint(x: 150, y: 200),
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)

        #expect(tokenNode.bounds == CGRect(bounds: token.size))
    }
}

@MainActor
struct TokenNodeDrawTests {
    static let backingScaleFactors = [2, 1]

    @Test(arguments: await backingScaleFactors)
    func `TokenNode is drawn correctly`(backingScaleFactor: Int) throws {
        let dungeon = Dungeon()

        let keys = try dungeon.addTokens([
            Token(size: .square(50),
                  asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp"))),
        ])

        let scene = DungeonScene(dungeon: dungeon, role: .dungeonMaster)
        let view = DungeonSceneView()
        view.presentScene(scene)

        let window = TestDungeonSceneWindow(backingScaleFactor: CGFloat(backingScaleFactor))
        window.presentView(view)

        let tokenNode = try #require(scene.childNode(withName: keys[0].nodeName) as? TokenNode)
        try assertSnapshot(of: #require(view.texture(from: tokenNode)),
                           as: .image,
                           named: "\(backingScaleFactor)x")
    }
}

@MainActor
struct TokenNodeFrameTests {
    @Test
    func `calculateAccumulatedFrame() returns SpriteNode size`() throws {
        let token = try Token(
            position: CGPoint(x: 150, y: 200),
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        scene.addChild(tokenNode)
        _ = tokenNode.update(from: token)

        #expect(tokenNode.calculateAccumulatedFrame() == CGRect(origin: token.position, bounds: token.size))
    }

    @Test
    func `calculateAccumulatedFrame() excludes OutlineNode`() async throws {
        let token = try Token(
            position: CGPoint(x: 150, y: 200),
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        try await expectToEventuallyEqual(actual: {
            tokenNode.outlineNode != nil
        }, expected: true, timeout: 30)
        scene.addChild(tokenNode)
        _ = tokenNode.update(from: token)

        #expect(tokenNode.calculateAccumulatedFrame() == CGRect(origin: token.position, bounds: token.size))
    }

    @Test
    func `calculateAccumulatedFrame() includes rotation`() throws {
        let angledSide: CGFloat = 50 * 2.squareRoot()
        let token = try Token(
            position: CGPoint(x: 150, y: 200),
            size: .square(50),
            rotation: .pi / 4,
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        scene.addChild(tokenNode)
        _ = tokenNode.update(from: token)

        #expect(tokenNode.calculateAccumulatedFrame()
            .isAlmostEqual(
                to: CGRect(origin: CGPoint(x: token.position.x - angledSide / 2, y: token.position.y - angledSide / 2),
                           size: .square(angledSide)),
                tolerance: 1e-6,
            ))
    }
}

@MainActor
struct TokenNodeInitTests {
    @Test
    func `init(forKey:url:size:) sets expected values`() throws {
        let key = Dungeon.Key()
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: key, url: #require(token.asset).url, size: token.size)

        #expect(tokenNode.key == key)
        #expect(tokenNode.zPosition == DungeonScene.ZPosition.tokens.rawValue)
    }

    @Test
    func `init(forKey:url:size:) creates SpriteNode`() throws {
        let token = try Token(
            position: CGPoint(x: 150, y: 200),
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)

        #expect(tokenNode.spriteNode.parent == tokenNode)
        #expect(tokenNode.spriteNode.position == .zero)
        #expect(tokenNode.spriteNode.anchorPoint == .center)
        #expect(tokenNode.spriteNode.size == token.size)
    }

    @Test
    func `init(forKey:url:size:) generates OutlineNode`() async throws {
        let token = try Token(
            position: CGPoint(x: 150, y: 200),
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)

        try await expectToEventuallyEqual(actual: {
            tokenNode.outlineNode != nil
        }, expected: true, timeout: 30)

        let outlineNode = try #require(tokenNode.outlineNode)
        #expect(outlineNode.parent == tokenNode)
        #expect(outlineNode.position == .zero)
        #expect(outlineNode.anchorPoint == .center)
        #expect(outlineNode.size.width > token.size.width)
        #expect(outlineNode.size.height > token.size.height)

        #expect(try #require(tokenNode.children.firstIndex(of: outlineNode)) > #require(tokenNode.children
                .firstIndex(of: tokenNode.spriteNode)))

        try assertSnapshot(of: #require(tokenNode.outlineNode?.texture), as: .image)
    }
}

@MainActor
struct TokenNodeOutlineColorTests {
    @Test
    func `outlineColor sets color of OutlineNode`() async throws {
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        try await expectToEventuallyEqual(actual: {
            tokenNode.outlineNode != nil
        }, expected: true, timeout: 30)

        tokenNode.outlineColor = .red

        #expect(tokenNode.outlineNode?.color.usingColorSpace(.deviceRGB)
            == .red.usingColorSpace(.deviceRGB))
    }

    @Test
    func `outlineColor sets color of in flight OutlineNode`() async throws {
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)

        tokenNode.outlineColor = .red

        try await expectToEventuallyEqual(actual: {
            tokenNode.outlineNode != nil
        }, expected: true, timeout: 30)

        #expect(tokenNode.outlineNode?.color.usingColorSpace(.deviceRGB)
            == .red.usingColorSpace(.deviceRGB))
    }
}

@MainActor
struct TokenNodeSizeTests {
    @Test
    func `size returns expected size`() throws {
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)

        #expect(tokenNode.size == .square(50))
    }

    @Test
    func `size returns new size`() throws {
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)

        tokenNode.size = .square(100)

        #expect(tokenNode.size == .square(100))
    }

    @Test
    func `size sets SpriteNode size`() throws {
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)

        tokenNode.size = .square(100)

        #expect(tokenNode.spriteNode.size == .square(100))
    }

    @Test
    func `size regenerates OutlineNode`() async throws {
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        try await expectToEventuallyEqual(actual: {
            tokenNode.outlineNode != nil
        }, expected: true, timeout: 30)
        var outlineNode = try #require(tokenNode.outlineNode)

        tokenNode.size = .square(100)

        try await expectToEventuallyEqual(actual: {
            tokenNode.outlineNode != outlineNode
        }, expected: true, timeout: 30)

        outlineNode = try #require(tokenNode.outlineNode)
        #expect(outlineNode.parent == tokenNode)
        #expect(outlineNode.position == .zero)
        #expect(outlineNode.anchorPoint == .center)
        #expect(outlineNode.size.width > token.size.width)
        #expect(outlineNode.size.height > token.size.height)

        #expect(try #require(tokenNode.children.firstIndex(of: outlineNode)) > #require(tokenNode.children
                .firstIndex(of: tokenNode.spriteNode)))

        try assertSnapshot(of: #require(tokenNode.outlineNode?.texture), as: .image)
    }

    @Test
    func `size regenerates in flight OutlineNode`() async throws {
        let token = try Token(
            size: .square(50),
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        tokenNode.size = .square(100)

        try await expectToEventuallyEqual(actual: {
            tokenNode.outlineNode != nil
        }, expected: true, timeout: 30)
        let outlineNode = try #require(tokenNode.outlineNode)

        #expect(outlineNode.size.width > token.size.width)
        #expect(outlineNode.size.height > token.size.height)

        try assertSnapshot(of: #require(tokenNode.outlineNode?.texture), as: .image)
    }
}

@MainActor
struct TokenNodeUpdateTests {
    @Test
    func `update(from:) returns false if no changes made`() throws {
        let token = try Token(
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        scene.addChild(tokenNode)
        _ = tokenNode.update(from: token)

        #expect(tokenNode.update(from: token) == false)
    }

    @Test
    func `update(from:) updates position`() throws {
        var token = try Token(
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        scene.addChild(tokenNode)
        _ = tokenNode.update(from: token)

        token.position = CGPoint(x: 200, y: 150)

        #expect(tokenNode.update(from: token) == true)
        #expect(tokenNode.position == token.position)
    }

    @Test
    func `update(from:) updates size`() throws {
        var token = try Token(
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        scene.addChild(tokenNode)
        _ = tokenNode.update(from: token)

        token.size = .square(50)

        #expect(tokenNode.update(from: token) == true)
        #expect(tokenNode.size == token.size)
    }

    @Test
    func `update(from:) updates zRotation`() throws {
        var token = try Token(
            asset: .url(URL.resource("token-owlbear-sublet-1024", extension: "webp")),
        )
        let scene = DungeonScene(dungeon: Dungeon(), role: .dungeonMaster)
        let tokenNode = try TokenNode(forKey: Dungeon.Key(), url: #require(token.asset).url, size: token.size)
        scene.addChild(tokenNode)
        _ = tokenNode.update(from: token)

        token.rotation = .pi / 4

        #expect(tokenNode.update(from: token) == true)
        #expect(tokenNode.zRotation.isAlmostEqual(to: token.rotation, tolerance: 1e-6))
    }
}
