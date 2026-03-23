//
//  MapTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import MaterialPlane

struct MapFromURLTests {
    @Test
    func `init(fromSecurityScopedResource:) creates fileWrapper`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.fileWrapper != nil)
        #expect(map.fileWrapper.preferredFilename == url.lastPathComponent)
    }

    @Test
    func `init(fromSecurityScopedResource:) sets default properties`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource.mapWinterCampDay23x16)
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.position == .zero)
        #expect(map.rotation == 0)
        #expect(map.grid == nil)
    }
}
