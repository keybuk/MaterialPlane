//
//  URL+PropertiesTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/20/26.
//

import Foundation
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

struct URLContentTypeTests {
    @Test
    func `contentType for file based on data`() throws {
        #expect(try URL.resource("map-winter-camp-day-23x16", extension: "webp").contentType == UTType.webP)
    }

    @Test
    func `contentType for file based on filename`() {
        #expect(URL(filePath: "test.png").contentType == UTType.png)
    }
}

struct URLFileTests {
    @Test
    func `filePath returns standardized path`() throws {
        let url = try URL.resource("map-winter-camp-day-23x16", extension: "webp")
        #expect(url.filePath == url.standardizedFileURL.path(percentEncoded: false))
    }

    @Test
    func `fileName returns filename part`() throws {
        let url = try URL.resource("map-winter-camp-day-23x16", extension: "webp")
        #expect(url.fileName == "map-winter-camp-day-23x16")
    }

    @Test
    func `isDescendant(of:)`() throws {
        let url = try URL.resource("map-winter-camp-day-23x16", extension: "webp")
        #expect(url.isDescendant(of: url.deletingLastPathComponent()))
    }

    @Test
    func `isDescendant(of:) returns false when not`() throws {
        let url = try URL.resource("map-winter-camp-day-23x16", extension: "webp")
        #expect(url.isDescendant(of: URL.desktopDirectory) == false)
    }
}
