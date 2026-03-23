//
//  UtilTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/18/26.
//

import Foundation
import OrderedCollections
import SpriteKit
import SwiftUI
import Testing
import UniformTypeIdentifiers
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

struct DecodableInitTests {
    struct Test: Codable {
        var string: String
        var int: Int
    }

    @Test
    func `init(from:) decodes a JSON object`() throws {
        let json = """
        {
            "string": "Test",
            "int": 42
        }
        """

        let value = try Test(from: #require(json.data(using: .utf8)))
        #expect(value.string == "Test")
        #expect(value.int == 42)
    }

    @Test
    func `init(from:using:) uses a custom JSONDecoder`() throws {
        let json = """
        "string": "Test",
        "int": 42
        """
        let decoder = JSONDecoder()
        decoder.assumesTopLevelDictionary = true

        let value = try Test(from: #require(json.data(using: .utf8)), using: decoder)
        #expect(value.string == "Test")
        #expect(value.int == 42)
    }
}

struct DictionaryTests {
    @Test
    func `updateValue(forKey:with:) with existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a") { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:with:) with non-existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c") { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a", default: 2) { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with non-existing key`() {
        var dict: [String: Int] = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c", default: 2) { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2, "c": 3])
    }
}

struct EdgeInsetsTests {
    @Test
    func `NSDirectionalEdgeInsets equal`() {
        let lhs = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        let rhs = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        #expect(lhs == rhs)
    }

    @Test
    func `NSDirectionalEdgeInsets not equal`() {
        let lhs = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        let rhs = NSDirectionalEdgeInsets(top: 10, leading: 5, bottom: 20, trailing: 15)
        #expect(lhs != rhs)
    }

    @Test
    func `centered returns center position`() {
        let insets = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        #expect(insets.centered == NSDirectionalEdgeInsets(top: 15, leading: 20, bottom: 15, trailing: 20))
    }

    @Test
    func `edges(_:)`() {
        let insets = EdgeInsets(top: 5, leading: 10, bottom: 15, trailing: 20)
        #expect(insets.edges([.top, .bottom]) == EdgeInsets(top: 5, leading: 0, bottom: 15, trailing: 0))
        #expect(insets.edges([.leading, .trailing]) == EdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 20))
    }
}

struct NSImageTests {
    @Test
    func `pngRepresentation is not nil`() throws {
        #expect(try NSImage(contentsOf: Resource.tokenGoblin1024)?.pngRepresentation != nil)
    }

    @Test
    func `pngRepresentation returns data of an image of the same size`() throws {
        let data = try #require(NSImage(contentsOf: Resource.tokenGoblin1024)?.pngRepresentation)
        let image = NSImage(data: data)
        #expect(image != nil)
        #expect(image?.size == NSSize(width: 1024, height: 1024))
    }
}

struct OrderedDictionaryTests {
    @Test
    func `updateValue(forKey:with:) with existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a") { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:with:) with non-existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c") { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "a", default: 2) { $0 += 1 } == 1)
        #expect(dict == ["a": 2, "b": 2])
    }

    @Test
    func `updateValue(forKey:default:with:) with non-existing key`() {
        var dict: OrderedDictionary<String, Int> = ["a": 1, "b": 2]
        #expect(dict.updateValue(forKey: "c", default: 2) { $0 += 1 } == nil)
        #expect(dict == ["a": 1, "b": 2, "c": 3])
    }
}

struct SecurityScopedFileWrapperTests {
    @Test
    func `init(url:) allows accessing a security scoped URL`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let fileWrapper = try SecurityScopedFileWrapper(url: url)
        #expect(fileWrapper.url == url)
        try #require(try fileWrapper.url.checkResourceIsReachable())
        _ = try #require(fileWrapper.regularFileContents)
    }
}

struct SKTextureFileWrapperTests {
    @Test
    func `init(fileWrapper:) works and maintains original image size`() throws {
        let fileWrapper = try FileWrapper(url: Resource.mapWinterCampDay23x16)
        let texture = SKTexture(fileWrapper: fileWrapper)
        #expect(texture != nil)
        #expect(texture?.size() == CGSize(width: 3220, height: 2240))
    }
}

struct TemporaryFileWrapperTests {
    @Test
    func `init(url:) makes a temporary copy of the URL`() throws {
        let fileWrapper = try TemporaryFileWrapper(url: Resource.mapWinterCampDay23x16)
        #expect(try fileWrapper.url != Resource.mapWinterCampDay23x16)
        #expect(fileWrapper.url.isFileURL)
        #expect(fileWrapper.url.standardizedFileURL.path
            .hasPrefix(URL.temporaryDirectory.standardizedFileURL.path))
        try #require(try fileWrapper.url.checkResourceIsReachable())
    }

    @Test
    func `init(regularFileWithContents:) creates a temporary file`() throws {
        let fileWrapper = try TemporaryFileWrapper(regularFileWithContents: Data())
        #expect(fileWrapper.url.isFileURL)
        #expect(fileWrapper.url.standardizedFileURL.path
            .hasPrefix(URL.temporaryDirectory.standardizedFileURL.path))
        try #require(try fileWrapper.url.checkResourceIsReachable())
    }

    @Test
    func `deinit() removes temporary file`() throws {
        let temporaryURL = try TemporaryFileWrapper(url: Resource.mapWinterCampDay23x16).url
        #expect(throws: NSError.self) {
            try temporaryURL.checkResourceIsReachable()
        }
    }
}

struct UndoManagerTests {
    @Test
    func `withoutUndoRegistration disables undo`() {
        let undoManager = UndoManager()
        undoManager.withoutUndoRegistration {
            undoManager.registerUndo(withTarget: undoManager) { _ in }
        }
        #expect(!undoManager.canUndo)
    }

    @Test
    func `withoutUndoRegistration only disables undo for closure`() {
        let undoManager = UndoManager()
        undoManager.withoutUndoRegistration {
            undoManager.registerUndo(withTarget: undoManager) { _ in }
        }
        undoManager.registerUndo(withTarget: undoManager) { _ in }
        #expect(undoManager.canUndo)
    }

    @Test
    func `withoutUndoRegistration returns value from closure`() {
        let undoManager = UndoManager()
        let value = undoManager.withoutUndoRegistration {
            42
        }
        #expect(value == 42)
    }

    @Test
    func `withoutUndoRegistration throws error closure`() {
        enum TestError: Error {
            case test
        }

        let undoManager = UndoManager()
        #expect(throws: TestError.test.self) {
            try undoManager.withoutUndoRegistration {
                throw TestError.test
            }
        }
    }
}

struct URLContentTypeTests {
    @Test
    func `contentType for file based on data`() throws {
        #expect(try Resource.mapWinterCampDay23x16.contentType == UTType.jpeg)
    }

    @Test
    func `contentType for file based on filename`() {
        #expect(URL(filePath: "test.png").contentType == UTType.png)
    }
}

struct WeakTests {
    @Test
    func `init sets value`() {
        let value = NSObject()
        let weak = Weak(value)
        #expect(weak.value === value)
    }

    @Test
    func `value becomes nil when original is deallocated`() {
        let weak = Weak(NSObject())
        #expect(weak.value == nil)
    }
}
