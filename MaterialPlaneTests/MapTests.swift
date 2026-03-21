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

struct MapFromURLTests {
    @Test
    func `init(fromSecurityScopedResource:) sets name and contentType from URL`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.name == "map-winter-camp-day-23x16.jpg")
        #expect(map.contentType == .jpeg)
    }

    @Test
    func `init(fromSecurityScopedResource:) creates fileWrapper`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.fileWrapper != nil)
        #expect(map.fileWrapper?.preferredFilename == map.name)
    }

    @Test
    func `init(id:fromSecurityScopedResource:) assigns the given id`() throws {
        let id = UUID()
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let map = try Map(id: id, fromSecurityScopedResource: url)
        #expect(map.id == id)
    }

    @Test
    func `init(fromSecurityScopedResource:) assigns a unique id each time`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let a = try Map(fromSecurityScopedResource: url)
        let b = try Map(fromSecurityScopedResource: url)
        #expect(a.id != b.id)
    }

    @Test
    func `init(fromSecurityScopedResource:) sets default properties`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.position == .zero)
        #expect(map.anchorPoint == .center)
        #expect(map.scale == .square(1))
        #expect(map.zRotation == 0)
    }
}
