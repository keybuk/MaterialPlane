//
//  NSImage+DataTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import AppKit
import Foundation
import Testing
@testable import MaterialPlane

struct NSImageTests {
    @Test
    func `pngRepresentation is not nil`() throws {
        #expect(try NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp"))?
            .pngRepresentation != nil)
    }

    @Test
    func `pngRepresentation returns data of an image of the same size`() throws {
        let data = try #require(NSImage(contentsOf: URL.resource("token-owlbear-sublet-1024", extension: "webp"))?
            .pngRepresentation)
        let image = NSImage(data: data)
        #expect(image != nil)
        #expect(image?.size == NSSize(width: 1024, height: 1024))
    }
}
