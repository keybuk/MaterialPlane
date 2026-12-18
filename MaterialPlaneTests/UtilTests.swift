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
@testable import MaterialPlane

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
    func `NSEdgeInsets equal`() {
        let lhs = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        let rhs = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        #expect(lhs == rhs)
    }

    @Test
    func `NSEdgeInsets not equal`() {
        let lhs = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        let rhs = NSEdgeInsets(top: 10, left: 5, bottom: 20, right: 15)
        #expect(lhs != rhs)
    }

    @Test
    func `zero returns zero insets`() {
        let insets = NSEdgeInsets.zero
        #expect(insets.centered == NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0))
    }

    @Test
    func `centered returns center position`() {
        let insets = NSEdgeInsets(top: 5, left: 10, bottom: 15, right: 20)
        #expect(insets.centered == NSEdgeInsets(top: 15, left: 20, bottom: 15, right: 20))
    }
}

struct NSImageTests {
    @Test
    func `pngRepresentation is not nil`() throws {
        #expect(try NSImage(contentsOf: Resource["token-goblin-1024", extension: "webp"])?.pngRepresentation != nil)
    }

    @Test
    func `pngRepresentation returns data of an image of the same size`() throws {
        let data = try #require(NSImage(contentsOf: Resource["token-goblin-1024", extension: "webp"])?
            .pngRepresentation)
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

struct SKTextureURLTests {
    @Test
    func `init(contentsOf:) works and maintains original image size`() throws {
        let texture = try SKTexture(contentsOf: Resource["map-winter-camp-day-23x16", extension: "webp"])
        #expect(texture != nil)
        #expect(texture?.size() == CGSize(width: 3220, height: 2240))
    }

    @Test
    func `init(contentsOf:) returns nil for missing file`() {
        let texture = SKTexture(contentsOf: URL.temporaryDirectory.appending(path: "\(UUID().uuidString).webp"))
        #expect(texture == nil)
    }
}

@MainActor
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
