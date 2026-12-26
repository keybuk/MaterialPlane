//
//  SKTexture+URLTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import SpriteKit
import Testing
@testable import MaterialPlane

struct SKTextureURLTests {
    @Test
    func `init(contentsOf:) works and maintains original image size`() throws {
        let texture = try SKTexture(contentsOf: URL.resource("map-forest-cottage-32x18", extension: "png"))
        #expect(texture != nil)
        #expect(texture?.size() == CGSize(width: 1600, height: 900))
    }

    @Test
    func `init(contentsOf:) returns nil for missing file`() {
        let texture = SKTexture(contentsOf: URL.temporaryDirectory.appending(path: "\(UUID().uuidString).webp"))
        #expect(texture == nil)
    }
}
