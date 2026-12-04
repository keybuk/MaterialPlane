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
        let url = try Resource.securityScopedBookmark(for: Resource["map-winter-camp-day-23x16", extension: "webp"])
        let map = try Map(fromSecurityScopedResource: url)
        #expect(map.fileWrapper != nil)
        #expect(map.fileWrapper.preferredFilename == url.lastPathComponent)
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

struct MapDetectGridTests {
    @Test
    func `detectGrid(inContentsOf:) detects grid in image`() async throws {
        let url = try Resource["map-winter-camp-day-23x16", extension: "webp"]
        let grid = await Map.detectGrid(inContentsOf: url)
        #expect(grid == CGRect(x: -70, y: 0, width: 140, height: 140))
    }

    @Test
    func `detectGrid(inContentsOf:) detects grid implied by artwork`() async throws {
        let url = try Resource["map-dungeon", extension: "jpg"]
        let grid = await Map.detectGrid(inContentsOf: url)
        #expect(grid == CGRect(x: -36, y: 0, width: 72, height: 72))
    }

    @Test
    func `detectGrid(inContentsOf:) detects grid in first frame of video`() async throws {
        // The 32 by 18 grid in the video is slightly smaller than, and centered within, its 1920 by 1080 frame.
        let url = try Resource["map-forest-cottage-32x18", extension: "mp4"]
        let grid = try #require(await Map.detectGrid(inContentsOf: url))
        #expect(abs(grid.width - 59.84) < 0.05)
        #expect(abs(grid.height - 59.84) < 0.05)
        #expect(abs(grid.midX - grid.width / 2) < 1 || abs(grid.midX + grid.width / 2) < 1)
        #expect(abs(grid.midY - grid.height / 2) < 1 || abs(grid.midY + grid.height / 2) < 1)
    }

    @Test
    func `detectGrid(inContentsOf:) returns nil for image without grid`() async throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let grid = await Map.detectGrid(inContentsOf: url)
        #expect(grid == nil)
    }

    @Test
    func `detectGrid(inContentsOf:) returns nil for file that isn't an image`() async throws {
        let url = try Resource["releases", extension: "json"]
        let grid = await Map.detectGrid(inContentsOf: url)
        #expect(grid == nil)
    }
}

struct MapGridFromCellTests {
    @Test
    func `grid(fromCell:imageSize:) returns grid square containing center`() {
        let grid = Map.grid(fromCell: CGRect(x: 0, y: 0, width: 140, height: 140),
                            imageSize: CGSize(width: 3220, height: 2240))
        #expect(grid == CGRect(x: -70, y: 0, width: 140, height: 140))
    }

    @Test
    func `grid(fromCell:imageSize:) flips offset from top`() {
        // Vertical lines 37 pixels right of each 70, and horizontal lines 13 pixels below.
        let grid = Map.grid(fromCell: CGRect(x: 37, y: 13, width: 70, height: 70),
                            imageSize: CGSize(width: 1400, height: 700))
        #expect(grid == CGRect(x: -33, y: -13, width: 70, height: 70))
    }
}
