//
//  NSImageTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/20/26.
//

import AppKit
import Testing
@testable import MaterialPlane

private class BundleLocator: NSObject {}

struct NSImageTests {
    @Test
    func `pngRepresentation is not nil`() throws {
        let resourceURL = try #require(
            Bundle(for: BundleLocator.self)
                .url(forResource: "token-goblin-1024", withExtension: "webp"),
            "Missing test resource",
        )

        #expect(NSImage(contentsOf: resourceURL)?.pngRepresentation != nil)
    }

    @Test
    func `pngRepresentation returns data of an image of the same size`() throws {
        let resourceURL = try #require(
            Bundle(for: BundleLocator.self)
                .url(forResource: "token-goblin-1024", withExtension: "webp"),
            "Missing test resource",
        )

        let data = try #require(NSImage(contentsOf: resourceURL)?.pngRepresentation)
        let image = NSImage(data: data)
        #expect(image != nil)
        #expect(image?.size == NSSize(width: 1024, height: 1024))
    }
}
