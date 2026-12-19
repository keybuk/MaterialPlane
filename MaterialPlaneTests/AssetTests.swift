//
//  AssetTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct AssetEquatableTests {
    @Test
    func `assets with the same filename and source are equal`() {
        let source = URL(filePath: "/tmp/original.jpg")

        #expect(Asset(filename: "map.jpg", source: source) == Asset(filename: "map.jpg", source: source))
        #expect(Asset(filename: "map.jpg") == Asset(filename: "map.jpg"))
    }

    @Test
    func `assets with different filenames are not equal`() {
        let source = URL(filePath: "/tmp/original.jpg")

        #expect(Asset(filename: "map.jpg", source: source) != Asset(filename: "other.jpg", source: source))
    }

    @Test
    func `assets with different sources are not equal`() {
        #expect(Asset(filename: "map.jpg", source: URL(filePath: "/tmp/original.jpg")) != Asset(filename: "map.jpg"))
    }
}

struct AssetInitTests {
    @Test
    func `init(url:) uses the file in place`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = Asset(url: url)

        #expect(asset.filename == "token-goblin-1024.webp")
        #expect(asset.source == url.standardizedFileURL)
    }

    @Test
    func `init(url:) gives the same asset for the same URL`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]

        #expect(Asset(url: url) == Asset(url: url))
    }

    @Test
    func `init(url:) gives different assets for files with the same name`() {
        let asset = Asset(url: URL(filePath: "/tmp/MM/Goblin.webp"))
        let otherAsset = Asset(url: URL(filePath: "/tmp/XMM/Goblin.webp"))

        #expect(asset.filename == otherAsset.filename)
        #expect(asset != otherAsset)
    }
}

struct AssetNumberingTests {
    @Test
    func `uniqueFilename(among:) ignores case`() {
        #expect(Asset(filename: "GOBLIN.webp").uniqueFilename(among: ["goblin.webp"]) == "GOBLIN~2.webp")
    }

    @Test
    func `uniqueFilename(among:) keeps a filename that isn't in use`() {
        #expect(Asset(filename: "Goblin.webp").uniqueFilename(among: []) == "Goblin.webp")
        #expect(Asset(filename: "Goblin.webp").uniqueFilename(among: ["orc.webp"]) == "Goblin.webp")
    }

    @Test
    func `uniqueFilename(among:) keeps a number that isn't in use`() {
        #expect(Asset(filename: "Goblin~3.webp").uniqueFilename(among: []) == "Goblin~3.webp")
        #expect(Asset(filename: "Goblin~3.webp").uniqueFilename(among: ["goblin.webp"]) == "Goblin~3.webp")
    }

    @Test
    func `uniqueFilename(among:) numbers a filename that's in use`() {
        #expect(Asset(filename: "Goblin.webp").uniqueFilename(among: ["goblin.webp"]) == "Goblin~2.webp")
        #expect(Asset(filename: "Goblin.webp")
            .uniqueFilename(among: ["goblin.webp", "goblin~2.webp"]) == "Goblin~3.webp")
        #expect(Asset(filename: "Goblin").uniqueFilename(among: ["goblin"]) == "Goblin~2")
    }

    @Test(arguments: [
        ("Goblin~2.webp", "Goblin.webp"),
        ("Goblin~12.webp", "Goblin.webp"),
        ("Goblin~2", "Goblin"),
        // Only a number at the end of the name is numbering.
        ("Goblin 2.webp", "Goblin 2~2.webp"),
        ("Goblin~Boss.webp", "Goblin~Boss~2.webp"),
        ("Goblin~2~3.webp", "Goblin~2.webp"),
        ("Goblin~.webp", "Goblin~~2.webp"),
        ("~2.webp", "~2~2.webp"),
        ("map-03.02-temple.webp", "map-03.02-temple~2.webp"),
    ])
    func `uniqueFilename(among:) replaces a number that's in use`(filename: String, expected: String) {
        #expect(Asset(filename: filename).uniqueFilename(among: [filename.lowercased()]) == expected)
    }

    @Test
    func `uniqueFilename(among:) uses the first free number`() {
        #expect(Asset(filename: "Goblin~2.webp")
            .uniqueFilename(among: ["goblin.webp", "goblin~2.webp", "goblin~3.webp"]) == "Goblin~4.webp")
    }
}
