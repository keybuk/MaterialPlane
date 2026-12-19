//
//  AssetStagingTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct AssetStagingTests {
    /// Staging directory of its own for each test, so that tests don't share staged copies.
    private let staging = AssetStaging(
        directory: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory),
    )

    @Test
    func `init(stagingSecurityScopedResource:) copies a security scoped file`() throws {
        let url = try Resource.securityScopedBookmark(for: Resource["token-goblin-1024", extension: "webp"])
        let asset = try Asset(stagingSecurityScopedResource: url)

        let source = try #require(asset.source)
        #expect(asset.filename == url.lastPathComponent)
        #expect(source.isDescendant(of: AssetStaging.shared.directory))
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
    }

    @Test
    func `removeDirectory() removes the staged files`() throws {
        let asset = try staging.stage(Data("Token".utf8), filename: "Token.txt")
        staging.removeDirectory()

        let source = try #require(asset.source)
        #expect(!FileManager.default.fileExists(atPath: source.filePath))
        #expect(!FileManager.default.fileExists(atPath: staging.directory.filePath))
    }

    @Test
    func `stage(_:filename:) writes the contents into the staging directory`() throws {
        let contents = Data("Token".utf8)
        let asset = try staging.stage(contents, filename: "Token.txt")

        let source = try #require(asset.source)
        #expect(asset.filename == "Token.txt")
        #expect(source.isDescendant(of: staging.directory))
        #expect(try Data(contentsOf: source) == contents)
    }

    @Test
    func `stage(copyOf:) copies the file into the staging directory`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try staging.stage(copyOf: url)

        let source = try #require(asset.source)
        #expect(asset.filename == url.lastPathComponent)
        #expect(source != url)
        #expect(source.isDescendant(of: staging.directory))
        #expect(source.lastPathComponent == asset.filename)
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
    }

    @Test
    func `stage(copyOf:) copies a file again once its staged copy is gone`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try staging.stage(copyOf: url)
        staging.removeDirectory()
        let otherAsset = try staging.stage(copyOf: url)

        let source = try #require(otherAsset.source)
        #expect(source != asset.source)
        #expect(try Data(contentsOf: source) == Data(contentsOf: url))
    }

    @Test
    func `stage(copyOf:) keeps different files with the same name apart`() throws {
        let url = try staging.stage(Data("Goblin".utf8), filename: "Token.txt").source
        let otherURL = try staging.stage(Data("Orc".utf8), filename: "Token.txt").source
        let asset = try staging.stage(copyOf: #require(url))
        let otherAsset = try staging.stage(copyOf: #require(otherURL))

        #expect(asset.filename == otherAsset.filename)
        #expect(asset.source != otherAsset.source)
        #expect(try Data(contentsOf: #require(asset.source)) == Data("Goblin".utf8))
        #expect(try Data(contentsOf: #require(otherAsset.source)) == Data("Orc".utf8))
    }

    @Test
    func `stage(copyOf:) shares the copy of a file staged before`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try staging.stage(copyOf: url)
        let otherAsset = try staging.stage(copyOf: url)

        #expect(asset == otherAsset)
    }

    @Test
    func `stage(copyOf:filename:) uses the given filename`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try staging.stage(copyOf: url, filename: "Goblin~2.webp")

        #expect(asset.filename == "Goblin~2.webp")
        #expect(asset.source?.lastPathComponent == "Goblin~2.webp")
    }

    @Test
    func `stage(copyOf:filename:) shares the copy of a file staged under another filename`() throws {
        let url = try Resource["token-goblin-1024", extension: "webp"]
        let asset = try staging.stage(copyOf: url)
        let otherAsset = try staging.stage(copyOf: url, filename: "Goblin~2.webp")

        #expect(otherAsset.filename == "Goblin~2.webp")
        #expect(otherAsset.source == asset.source)
    }
}
