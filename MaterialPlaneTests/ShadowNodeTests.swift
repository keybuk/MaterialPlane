//
//  ShadowNodeTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/22/26.
//

import SpriteKit
import Testing
@testable import MaterialPlane

@MainActor
struct ShadowNodeInitTests {
    @Test
    func `init(texture:size:) has expected zPosition`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image), size: .square(50))

        #expect(shadowNode.zPosition == DungeonScene.ZPosition.tokens.rawValue)
    }

    @Test
    func `init(texture:size:) creates BackgroundNode`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image), size: .square(50))

        #expect(shadowNode.backgroundNode.parent == shadowNode)
        #expect(shadowNode.backgroundNode.position == .zero)
        #expect(shadowNode.backgroundNode.anchorPoint == .center)
        #expect(shadowNode.backgroundNode.size == .square(50))
        #expect(shadowNode.backgroundNode.color.usingColorSpace(.deviceRGB)
            == .black.withAlphaComponent(0.5).usingColorSpace(.deviceRGB))
    }

    @Test
    func `init(texture:color:size:) sets BackgroundNode color`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image),
                                    color: .blue,
                                    size: .square(50))

        #expect(shadowNode.backgroundNode.parent == shadowNode)
        #expect(shadowNode.backgroundNode.position == .zero)
        #expect(shadowNode.backgroundNode.anchorPoint == .center)
        #expect(shadowNode.backgroundNode.size == .square(50))
        #expect(shadowNode.backgroundNode.color.usingColorSpace(.deviceRGB) == .blue.usingColorSpace(.deviceRGB))
    }

    @Test
    func `init(texture:size:) creates SpriteNode`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image), size: .square(50))

        #expect(shadowNode.maskNode == shadowNode.spriteNode)
        #expect(shadowNode.spriteNode.position == .zero)
        #expect(shadowNode.spriteNode.anchorPoint == .center)
        #expect(shadowNode.spriteNode.size == .square(50))
    }
}

@MainActor
struct ShadowNodeSizeTests {
    @Test
    func `size returns expected size`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image), size: .square(50))

        #expect(shadowNode.size == .square(50))
    }

    @Test
    func `size sets new size`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image), size: .square(50))

        shadowNode.size = .square(100)

        #expect(shadowNode.size == .square(100))
    }

    @Test
    func `size sets backgroundNode size`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image), size: .square(50))

        shadowNode.size = .square(100)

        #expect(shadowNode.backgroundNode.size == .square(100))
    }

    @Test
    func `size sets spriteNode size`() throws {
        let image = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp")))
        let shadowNode = ShadowNode(texture: SKTexture(image: image), size: .square(50))

        shadowNode.size = .square(100)

        #expect(shadowNode.spriteNode.size == .square(100))
    }
}
