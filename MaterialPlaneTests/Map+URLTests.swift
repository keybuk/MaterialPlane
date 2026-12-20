//
//  Map+URLTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import MaterialPlane

@MainActor
struct MapFromURLTests {
    @Test
    func `init(fromSecurityScopedResource:) stages asset`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.asset != nil)
        #expect(try #require(map.asset).name == url.lastPathComponent)

        let source = try #require(map.asset?.url)
        #expect(source.isDescendant(of: AssetStage.shared.directory))
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
    }

    @Test
    func `init(fromSecurityScopedResource:) sets default properties`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.position == .zero)
        #expect(map.rotation == 0)
        #expect(map.grid == nil)
    }
}
