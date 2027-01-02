//
//  CuratorTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct CuratorTests {
    /// Path of the artwork that the tests stage.
    private static let path = "bestiary/tokens/XMF/Goblin Bailiff.webp"

    /// Directory of its own for each test, removed when the test is done with it.
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)

    /// Returns a file to stage.
    /// - Parameter contents: Text that the file holds.
    /// - Returns: URL of the file, in the directory of the test.
    /// - Throws: An error if the file can't be written.
    private func file(_ contents: String) throws -> URL {
        let sourceDirectory = directory.appending(path: "Source", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: sourceDirectory, withIntermediateDirectories: true)

        let fileURL = sourceDirectory.appending(path: UUID().uuidString, directoryHint: .notDirectory)
        try Data(contents.utf8).write(to: fileURL)
        return fileURL
    }

    /// Returns the URL that artwork is kept at.
    /// - Parameter path: Path of the artwork.
    /// - Returns: URL of its file under the directory that the curators of the tests keep artwork in.
    private func keptURL(at path: String = Self.path) -> URL {
        directory.appending(path: "Kept", directoryHint: .isDirectory)
            .appending(path: path, directoryHint: .notDirectory)
    }

    /// Returns a curator that keeps artwork in the directory of the test.
    /// - Returns: Curator.
    private func curator() -> Curator {
        Curator(directory: directory.appending(path: "Kept", directoryHint: .isDirectory))
    }

    @Test
    func `stage(_:at:) leaves the kept artwork as it was`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()

        try await curator.stage(file("Goblin"), at: Self.path)
        #expect(!FileManager.default.fileExists(atPath: keptURL().filePath))
    }

    @Test
    func `stage(_:at:) leaves the file it copies`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()
        let fileURL = try file("Goblin")

        try await curator.stage(fileURL, at: Self.path)
        try await curator.commit()
        #expect(try Data(contentsOf: fileURL) == Data("Goblin".utf8))
    }

    @Test
    func `stage(_:at:) throws for a path that leaves the directory`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()
        let fileURL = try file("Goblin")

        await #expect(throws: CocoaError.self) {
            try await curator.stage(fileURL, at: "bestiary/../../Goblin Bailiff.webp")
        }
    }

    @Test
    func `commit() moves the staged artwork to its place`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()

        try await curator.stage(file("Goblin"), at: Self.path)
        try await curator.commit()
        #expect(try Data(contentsOf: keptURL()) == Data("Goblin".utf8))
    }

    @Test
    func `commit() replaces the artwork kept before`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()
        try await curator.stage(file("Goblin"), at: Self.path)
        try await curator.commit()

        try await curator.stage(file("Goblin Bailiff"), at: Self.path)
        try await curator.commit()
        #expect(try Data(contentsOf: keptURL()) == Data("Goblin Bailiff".utf8))
    }

    @Test
    func `commit() moves the artwork staged last`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()

        try await curator.stage(file("Goblin"), at: Self.path)
        try await curator.stage(file("Goblin Bailiff"), at: Self.path)
        try await curator.commit()
        #expect(try Data(contentsOf: keptURL()) == Data("Goblin Bailiff".utf8))
    }

    @Test
    func `discard() leaves the kept artwork as it was`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()
        try await curator.stage(file("Goblin"), at: Self.path)
        try await curator.commit()

        try await curator.stage(file("Goblin Bailiff"), at: Self.path)
        await curator.discard()
        try await curator.commit()
        #expect(try Data(contentsOf: keptURL()) == Data("Goblin".utf8))
    }

    @Test
    func `hasFile(at:) is true for artwork that is staged or kept`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()
        let hasFileBefore = await curator.hasFile(at: Self.path)
        #expect(!hasFileBefore)

        try await curator.stage(file("Goblin"), at: Self.path)
        let hasStagedFile = await curator.hasFile(at: Self.path)
        #expect(hasStagedFile)

        try await curator.commit()
        let hasKeptFile = await curator.hasFile(at: Self.path)
        let hasOtherFile = await curator.hasFile(at: "covers/XMF.webp")
        #expect(hasKeptFile)
        #expect(!hasOtherFile)
    }

    @Test
    func `hasFile(at:) is false for artwork that was discarded`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()

        try await curator.stage(file("Goblin"), at: Self.path)
        await curator.discard()
        let hasFile = await curator.hasFile(at: Self.path)
        #expect(!hasFile)
    }

    @Test
    func `remove(at:) removes the kept artwork and leaves the rest`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()
        try await curator.stage(file("Goblin"), at: Self.path)
        try await curator.stage(file("Monster Manifest"), at: "covers/XMF.webp")
        try await curator.commit()

        await curator.remove(at: [Self.path, "bestiary/tokens/XMF/Goblin Bailiff Boss.webp"])

        #expect(!FileManager.default.fileExists(atPath: keptURL().filePath))
        #expect(try Data(contentsOf: keptURL(at: "covers/XMF.webp")) == Data("Monster Manifest".utf8))
    }

    @Test
    func `remove(at:) leaves a file outside the directory`() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let curator = curator()
        try await curator.stage(file("Goblin"), at: Self.path)
        try await curator.commit()
        let fileURL = try file("Outside")

        await curator.remove(at: ["../Source/\(fileURL.lastPathComponent)"])

        #expect(try Data(contentsOf: fileURL) == Data("Outside".utf8))
    }
}
