//
//  AssetTests.swift
//  MaterialPlaneTests
//

import Foundation
import Testing
@testable import MaterialPlane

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

struct AssetNumberingTests {
    @Test(arguments: [
        ("Goblin.webp", "Goblin.webp"),
        ("Goblin~2.webp", "Goblin.webp"),
        ("Goblin~12.webp", "Goblin.webp"),
        ("Goblin~2", "Goblin"),
        ("Goblin", "Goblin"),
        // Only a number at the end of the name is numbering.
        ("Goblin 2.webp", "Goblin 2.webp"),
        ("Goblin~Boss.webp", "Goblin~Boss.webp"),
        ("Goblin~2~3.webp", "Goblin~2.webp"),
        ("Goblin~.webp", "Goblin~.webp"),
        ("~2.webp", "~2.webp"),
        ("map-03.02-temple.webp", "map-03.02-temple.webp"),
        // Numbering from documents saved with FileWrapper.
        ("1__#$!@%!#__Goblin.webp", "Goblin.webp"),
        ("12__#$!@%!#__Goblin.webp", "Goblin.webp"),
        ("Goblin__#$!@%!#__Boss.webp", "Goblin__#$!@%!#__Boss.webp"),
    ])
    func `preferredFilename removes numbering`(filename: String, expected: String) {
        #expect(Asset(filename: filename).preferredFilename == expected)
    }

    @Test
    func `uniqueFilename(_:among:) keeps a filename that isn't in use`() {
        #expect(Asset.uniqueFilename("Goblin.webp", among: []) == "Goblin.webp")
        #expect(Asset.uniqueFilename("Goblin.webp", among: ["orc.webp"]) == "Goblin.webp")
    }

    @Test
    func `uniqueFilename(_:among:) numbers a filename that's in use`() {
        #expect(Asset.uniqueFilename("Goblin.webp", among: ["goblin.webp"]) == "Goblin~2.webp")
        #expect(Asset.uniqueFilename("Goblin.webp", among: ["goblin.webp", "goblin~2.webp"]) == "Goblin~3.webp")
        #expect(Asset.uniqueFilename("Goblin", among: ["goblin"]) == "Goblin~2")
    }

    @Test
    func `uniqueFilename(_:among:) ignores case`() {
        #expect(Asset.uniqueFilename("GOBLIN.webp", among: ["goblin.webp"]) == "GOBLIN~2.webp")
    }

    @Test
    func `uniqueFilename(_:among:) result has the original as its preferredFilename`() {
        let filename = Asset.uniqueFilename("Goblin.webp", among: ["goblin.webp"])

        #expect(Asset(filename: filename).preferredFilename == "Goblin.webp")
    }
}

struct AssetStagingTests {
    @Test
    func `stage(copyOf:) copies the file into the staging directory`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try AssetStaging.stage(copyOf: url)

        let source = try #require(asset.source)
        #expect(asset.filename == url.lastPathComponent)
        #expect(source != url)
        #expect(source.isDescendant(of: AssetStaging.directory))
        #expect(source.lastPathComponent == asset.filename)
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
    }

    @Test
    func `stage(copyOf:) keeps copies with the same name apart`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try AssetStaging.stage(copyOf: url)
        let otherAsset = try AssetStaging.stage(copyOf: url)

        #expect(asset.filename == otherAsset.filename)
        #expect(asset.source != otherAsset.source)
    }

    @Test
    func `stage(copyOf:filename:) uses the given filename`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try AssetStaging.stage(copyOf: url, filename: "Goblin~2.webp")

        #expect(asset.filename == "Goblin~2.webp")
        #expect(asset.source?.lastPathComponent == "Goblin~2.webp")
    }

    @Test
    func `stage(_:filename:) writes the contents into the staging directory`() throws {
        let contents = Data("Token".utf8)
        let asset = try AssetStaging.stage(contents, filename: "Token.txt")

        let source = try #require(asset.source)
        #expect(asset.filename == "Token.txt")
        #expect(source.isDescendant(of: AssetStaging.directory))
        #expect(try Data(contentsOf: source) == contents)
    }

    @Test
    func `init(stagingSecurityScopedResource:) copies a security scoped file`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        let asset = try Asset(stagingSecurityScopedResource: url)

        let source = try #require(asset.source)
        #expect(asset.filename == url.lastPathComponent)
        #expect(source.isDescendant(of: AssetStaging.directory))
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
    }
}
