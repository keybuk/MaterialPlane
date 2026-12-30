//
//  QuartermasterTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/3/26.
//

import Foundation
import Testing
@testable import MaterialPlane

@MainActor
struct QuartermasterTests {
    /// Quartermaster of its own for each test, so that tests don't share staged copies.
    private let quartermaster = Quartermaster(
        directory: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory),
    )

    /// Returns the URL of an asset.
    /// - Parameter asset: Asset expected to refer to its file by URL.
    /// - Returns: URL of the file.
    private func fileURL(of asset: Asset) throws -> URL {
        guard case let .url(url) = asset else {
            throw CocoaError(.fileNoSuchFile)
        }

        return url
    }

    @Test
    func `removeDirectory() removes the staged files`() throws {
        let url = try fileURL(of: quartermaster.stage(Data("Token".utf8), filename: "Token.txt"))
        quartermaster.removeDirectory()

        #expect(!FileManager.default.fileExists(atPath: url.filePath))
        #expect(!FileManager.default.fileExists(atPath: quartermaster.directory.filePath))
    }

    @Test
    func `stage(_:) copies the file into the stage directory`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp")
        let stagedURL = try fileURL(of: quartermaster.stage(.url(url)))

        #expect(stagedURL != url)
        #expect(stagedURL.isDescendant(of: quartermaster.directory))
        #expect(stagedURL.lastPathComponent == url.lastPathComponent)
        #expect(try Data(contentsOf: stagedURL) == Data(contentsOf: url))
    }

    @Test
    func `stage(_:) copies a security scoped file`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp").securityScopedBookmark()
        let stagedURL = try fileURL(of: quartermaster.stage(.url(url)))

        #expect(stagedURL.isDescendant(of: quartermaster.directory))
        #expect(try Data(contentsOf: stagedURL) == Data(contentsOf: url))
    }

    @Test
    func `stage(_:) copies a file again once its staged copy is gone`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp")
        let asset = try quartermaster.stage(.url(url))
        quartermaster.removeDirectory()
        let otherAsset = try quartermaster.stage(.url(url))

        #expect(otherAsset != asset)
        #expect(try Data(contentsOf: fileURL(of: otherAsset)) == Data(contentsOf: url))
    }

    @Test
    func `stage(_:) keeps different files with the same name apart`() throws {
        let asset = try quartermaster.stage(Data("Goblin".utf8), filename: "Token.txt")
        let otherAsset = try quartermaster.stage(Data("Orc".utf8), filename: "Token.txt")

        #expect(asset.name == otherAsset.name)
        #expect(asset != otherAsset)
        #expect(try Data(contentsOf: fileURL(of: asset)) == Data("Goblin".utf8))
        #expect(try Data(contentsOf: fileURL(of: otherAsset)) == Data("Orc".utf8))
    }

    @Test
    func `stage(_:) removes the number from the name of the file`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp")
        let numberedAsset = try quartermaster.stage(.url(url), filename: "Goblin~2.webp")
        let asset = try quartermaster.stage(numberedAsset)

        #expect(asset != numberedAsset)
        #expect(asset.name == "Goblin.webp")
        #expect(try Data(contentsOf: fileURL(of: asset)) == Data(contentsOf: fileURL(of: numberedAsset)))
    }

    @Test
    func `stage(_:) returns an asset that's already staged`() throws {
        let asset = try quartermaster.stage(.url(URL.resource("token-goblin-1024", extension: "webp")))

        #expect(try quartermaster.stage(asset) == asset)
    }

    @Test
    func `stage(_:) shares the copy of a file staged before`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp")

        #expect(try quartermaster.stage(.url(url)) == quartermaster.stage(.url(url)))
    }

    @Test
    func `stage(_:) throws for an asset in a document`() {
        #expect(throws: CocoaError.self) {
            try quartermaster.stage(.filename("Goblin.webp"))
        }
    }

    @Test
    func `stage(_:filename:) uses the filename as given`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp")
        let stagedURL = try fileURL(of: quartermaster.stage(.url(url), filename: "Goblin~2.webp"))

        #expect(stagedURL.isDescendant(of: quartermaster.directory))
        #expect(stagedURL.lastPathComponent == "Goblin~2.webp")
        #expect(try Data(contentsOf: stagedURL) == Data(contentsOf: url))
    }

    @Test
    func `stage(_:filename:) returns an asset that's already staged under the filename`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp")
        let asset = try quartermaster.stage(.url(url), filename: "Goblin~2.webp")

        #expect(try quartermaster.stage(asset, filename: "Goblin~2.webp") == asset)
    }

    @Test
    func `stage(_:filename:) stages a file again under another filename`() throws {
        let url = try URL.resource("token-goblin-1024", extension: "webp")
        let asset = try quartermaster.stage(.url(url))
        let otherAsset = try quartermaster.stage(.url(url), filename: "Goblin~2.webp")

        #expect(otherAsset != asset)
        #expect(otherAsset.name == "Goblin~2.webp")
        #expect(try Data(contentsOf: fileURL(of: otherAsset)) == Data(contentsOf: url))
    }

    @Test
    func `stage(_:filename:) writes the contents into the stage directory`() throws {
        let contents = Data("Token".utf8)
        let stagedURL = try fileURL(of: quartermaster.stage(contents, filename: "Token.txt"))

        #expect(stagedURL.isDescendant(of: quartermaster.directory))
        #expect(stagedURL.lastPathComponent == "Token.txt")
        #expect(try Data(contentsOf: stagedURL) == contents)
    }

    @Test
    func `stage(_:filename:) removes the number from the name of the contents`() throws {
        let asset = try quartermaster.stage(Data("Token".utf8), filename: "Token~2.txt")

        #expect(asset.name == "Token.txt")
    }
}
