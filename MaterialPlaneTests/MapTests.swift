//
//  MapTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

private class BundleLocator: NSObject {}

struct MapFromURLTests {
    private var mapURL: URL {
        get throws {
            let url = try #require(
                Bundle(for: BundleLocator.self)
                    .url(forResource: "map-winter-camp-day-23x16", withExtension: "jpg"),
                "Missing test resource",
            )

            let bookmarkData = try url.bookmarkData(
                options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
            )

            var isStale = false
            return try URL(resolvingBookmarkData: bookmarkData,
                           options: .withSecurityScope,
                           bookmarkDataIsStale: &isStale)
        }
    }

    @Test
    func `init(fromSecurityScopedResource:) sets name and contentType from URL`() throws {
        let map = try Map(fromSecurityScopedResource: mapURL)
        #expect(map.name == "map-winter-camp-day-23x16.jpg")
        #expect(map.contentType == .jpeg)
    }

    @Test
    func `init(fromSecurityScopedResource:) creates fileWrapper`() throws {
        let map = try Map(fromSecurityScopedResource: mapURL)
        #expect(map.fileWrapper != nil)
        #expect(map.fileWrapper?.preferredFilename == map.name)
    }

    @Test
    func `init(id:fromSecurityScopedResource:) assigns the given id`() throws {
        let id = UUID()
        let map = try Map(id: id, fromSecurityScopedResource: mapURL)
        #expect(map.id == id)
    }

    @Test
    func `init(fromSecurityScopedResource:) assigns a unique id each time`() throws {
        let a = try Map(fromSecurityScopedResource: mapURL)
        let b = try Map(fromSecurityScopedResource: mapURL)
        #expect(a.id != b.id)
    }

    @Test
    func `init(fromSecurityScopedResource:) sets default properties`() throws {
        let map = try Map(fromSecurityScopedResource: mapURL)
        #expect(map.position == .zero)
        #expect(map.anchorPoint == .center)
        #expect(map.scale == .square(1))
        #expect(map.zRotation == 0)
    }
}
