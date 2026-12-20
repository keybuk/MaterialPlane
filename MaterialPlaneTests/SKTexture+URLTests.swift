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
        let texture = try SKTexture(contentsOf: URL.resource("map-winter-camp-day-23x16", extension: "webp"))
        #expect(texture != nil)
        #expect(texture?.size() == CGSize(width: 3220, height: 2240))
    }

    @Test
    func `init(contentsOf:) returns nil for missing file`() {
        let texture = SKTexture(contentsOf: URL.temporaryDirectory.appending(path: "\(UUID().uuidString).webp"))
        #expect(texture == nil)
    }
}
