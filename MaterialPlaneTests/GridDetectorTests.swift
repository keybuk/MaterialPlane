//
//  GridDetectorTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/3/26.
//

import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import MaterialPlane

/// Returns the image from a test resource.
private func resourceImage(_ resource: String, extension ext: String) throws -> CGImage {
    let imageSource = try #require(CGImageSourceCreateWithURL(Resource[resource, extension: ext] as CFURL, nil))
    return try #require(CGImageSourceCreateImageAtIndex(imageSource, 0, nil))
}

/// Returns an image created by drawing into a bitmap context.
private func drawnImage(width: Int, height: Int, draw: (CGContext) -> Void) throws -> CGImage {
    let context = try #require(CGContext(data: nil,
                                         width: width,
                                         height: height,
                                         bitsPerComponent: 8,
                                         bytesPerRow: 0,
                                         space: CGColorSpaceCreateDeviceRGB(),
                                         bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
    draw(context)
    return try #require(context.makeImage())
}

/// Returns an image of a single color.
private func flatImage(width: Int, height: Int) throws -> CGImage {
    try drawnImage(width: width, height: height) { context in
        context.setFillColor(red: 0.35, green: 0.45, blue: 0.3, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    }
}

struct GridDetectorDetectGridTests {
    @Test
    func `detectGrid(in:) detects grid drawn over map`() throws {
        let image = try resourceImage("map-winter-camp-day-23x16", extension: "webp")
        let grid = GridDetector.detectGrid(in: image)
        #expect(grid == CGRect(x: 0, y: 0, width: 140, height: 140))
    }

    @Test
    func `detectGrid(in:) detects grid implied by artwork`() throws {
        let image = try resourceImage("map-dungeon", extension: "jpg")
        let grid = GridDetector.detectGrid(in: image)
        #expect(grid == CGRect(x: 0, y: 0, width: 72, height: 72))
    }

    @Test
    func `detectGrid(in:) detects offset of grid`() throws {
        // Grid lines every 70 pixels, centered 37 pixels from the left and 13 pixels from the top.
        let image = try drawnImage(width: 1500, height: 1100) { context in
            context.setFillColor(red: 0.35, green: 0.45, blue: 0.3, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 1500, height: 1100))

            context.setFillColor(red: 0.2, green: 0.3, blue: 0.2, alpha: 1)
            for x in stride(from: 36, to: 1500, by: 70) {
                context.fill(CGRect(x: x, y: 0, width: 2, height: 1100))
            }
            for y in stride(from: 12, to: 1100, by: 70) {
                context.fill(CGRect(x: 0, y: 1100 - y - 2, width: 1500, height: 2))
            }
        }

        let grid = try #require(GridDetector.detectGrid(in: image))
        #expect(grid.size == .square(70))
        #expect(abs(grid.minX - 37) < 1)
        #expect(abs(grid.minY - 13) < 1)
    }

    @Test
    func `detectGrid(in:) detects grid that isn't whole pixels`() throws {
        // Grid lines every 141.3 pixels, drawn on the nearest pixel.
        let image = try drawnImage(width: 3000, height: 2200) { context in
            context.setFillColor(red: 0.35, green: 0.45, blue: 0.3, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 3000, height: 2200))

            context.setFillColor(red: 0.2, green: 0.3, blue: 0.2, alpha: 1)
            for x in stride(from: 74.0, to: 3000, by: 141.3) {
                context.fill(CGRect(x: x.rounded() - 1, y: 0, width: 3, height: 2200))
            }
            for y in stride(from: 25.0, to: 2200, by: 141.3) {
                context.fill(CGRect(x: 0, y: 2200 - y.rounded() - 2, width: 3000, height: 3))
            }
        }

        let grid = try #require(GridDetector.detectGrid(in: image))
        #expect(abs(grid.width - 141.3) < 0.05)
        #expect(abs(grid.height - 141.3) < 0.05)
        #expect(abs(grid.minX - 74.5) < 1)
        #expect(abs(grid.minY - 25.5) < 1)
    }

    @Test
    func `detectGrid(in:) detects faint grid inside border`() throws {
        // Textured background, with a heavy border around faint grid lines every 86.4 pixels that stop short of it.
        let image = try drawnImage(width: 2000, height: 2600) { context in
            guard let data = context.data else { return }

            var state: UInt32 = 1
            let bytes = data.bindMemory(to: UInt8.self, capacity: context.bytesPerRow * context.height)
            for index in 0..<context.bytesPerRow * context.height {
                state = state &* 1_664_525 &+ 1_013_904_223
                bytes[index] = 150 + UInt8(truncatingIfNeeded: state >> 24) % 24
            }

            context.setStrokeColor(gray: 0.1, alpha: 1)
            context.setLineWidth(24)
            context.stroke(CGRect(x: 80, y: 80, width: 1840, height: 2440))

            context.setFillColor(gray: 0.3, alpha: 0.2)
            for x in stride(from: 230.0, to: 1800, by: 86.4) {
                context.fill(CGRect(x: x.rounded() - 1, y: 200, width: 2, height: 2200))
            }
            for y in stride(from: 215.0, to: 2400, by: 86.4) {
                context.fill(CGRect(x: 200, y: 2600 - y.rounded() - 1, width: 1600, height: 2))
            }
        }

        let grid = try #require(GridDetector.detectGrid(in: image))
        #expect(abs(grid.width - 86.4) < 0.1)
        #expect(abs(grid.height - 86.4) < 0.1)
        #expect(abs(grid.minX - 230.0.truncatingRemainder(dividingBy: 86.4)) < 1.5)
        #expect(abs(grid.minY - 215.0.truncatingRemainder(dividingBy: 86.4)) < 1.5)
    }

    @Test
    func `detectGrid(in:) detects grid of many small squares`() throws {
        // Grid lines every 24 pixels are too close together to survive the image being reduced to find them.
        let image = try drawnImage(width: 3000, height: 3000) { context in
            context.setFillColor(red: 0.35, green: 0.45, blue: 0.3, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 3000, height: 3000))

            context.setFillColor(red: 0.2, green: 0.3, blue: 0.2, alpha: 1)
            for position in stride(from: 11, to: 3000, by: 24) {
                context.fill(CGRect(x: position, y: 0, width: 2, height: 3000))
                context.fill(CGRect(x: 0, y: 3000 - position - 2, width: 3000, height: 2))
            }
        }

        let grid = try #require(GridDetector.detectGrid(in: image))
        #expect(grid.size == .square(24))
        #expect(abs(grid.minX - 12) < 1)
        #expect(abs(grid.minY - 12) < 1)
    }

    @Test
    func `detectGrid(in:) returns nil for lines of text`() throws {
        // Evenly spaced lines of words of differing lengths repeat down the page, but not across it.
        let image = try drawnImage(width: 1400, height: 900) { context in
            context.setFillColor(red: 0.9, green: 0.9, blue: 0.85, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 1400, height: 900))

            // Linear congruential generator so the words are the same on every run.
            var state: UInt32 = 1
            context.setFillColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
            for y in stride(from: 30, to: 870, by: 40) {
                var x = 100
                while x < 1200 {
                    state = state &* 1_664_525 &+ 1_013_904_223
                    let width = 20 + Int(state >> 24) % 100
                    context.fill(CGRect(x: x, y: y, width: width, height: 12))
                    x += width + 14
                }
            }
        }
        #expect(GridDetector.detectGrid(in: image) == nil)
    }

    @Test
    func `detectGrid(in:) returns nil for image without features`() throws {
        let image = try flatImage(width: 1400, height: 900)
        #expect(GridDetector.detectGrid(in: image) == nil)
    }

    @Test
    func `detectGrid(in:) returns nil for noise`() throws {
        let image = try drawnImage(width: 1400, height: 900) { context in
            guard let data = context.data else { return }

            // Linear congruential generator so the noise is the same on every run.
            var state: UInt32 = 1
            let bytes = data.bindMemory(to: UInt8.self, capacity: context.bytesPerRow * context.height)
            for index in 0..<context.bytesPerRow * context.height {
                state = state &* 1_664_525 &+ 1_013_904_223
                bytes[index] = UInt8(truncatingIfNeeded: state >> 24)
            }
        }
        #expect(GridDetector.detectGrid(in: image) == nil)
    }

    @Test
    func `detectGrid(in:) returns nil for artwork without grid`() throws {
        let image = try resourceImage("token-goblin-1024", extension: "webp")
        #expect(GridDetector.detectGrid(in: image) == nil)
    }
}

/// Maps chosen for the ways in which their grids are hard to detect.
struct GridDetectorMapTests {
    @Test
    func `detectGrid(in:) detects faint grid that stops short of decorative border`() throws {
        // The grid isn't a whole number of pixels, and starts partway into the image.
        let image = try resourceImage("map-temple-of-orcus", extension: "webp")
        let grid = try #require(GridDetector.detectGrid(in: image))
        #expect(abs(grid.width - 86.4) < 0.05)
        #expect(abs(grid.height - 86.4) < 0.05)
        #expect(abs(grid.minX - 26.1) < 1)
        #expect(abs(grid.minY - 14.1) < 1)
    }

    @Test
    func `detectGrid(in:) detects grid in small map with border and title`() throws {
        let image = try resourceImage("map-courier", extension: "jpg")
        let grid = try #require(GridDetector.detectGrid(in: image))
        #expect(abs(grid.width - 52.79) < 0.05)
        #expect(abs(grid.height - 52.79) < 0.05)
        #expect(abs(grid.minX - 18.9) < 1)
        #expect(abs(grid.minY - 37.8) < 1)
    }

    @Test
    func `detectGrid(in:) detects grid over dark and busy artwork`() throws {
        let image = try resourceImage("map-snowy-town-center-night-36x25", extension: "jpg")
        let grid = GridDetector.detectGrid(in: image)
        #expect(grid == CGRect(x: 0, y: 0, width: 72, height: 72))
    }

    @Test
    func `detectGrid(in:) detects wide grid lines at print resolution`() throws {
        // Lines this wide have edges far enough apart to be mistaken for a grid offset by half a square.
        let image = try resourceImage("map-snowy-village-print-23x16", extension: "jpg")
        let grid = GridDetector.detectGrid(in: image)
        #expect(grid == CGRect(x: 0, y: 0, width: 300, height: 300))
    }

    @Test
    func `detectGrid(in:) returns nil for map without grid`() throws {
        let image = try resourceImage("map-arctic-tundra-gridless", extension: "jpg")
        #expect(GridDetector.detectGrid(in: image) == nil)
    }
}
