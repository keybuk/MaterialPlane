//
//  ImportProgressTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation
import SwiftData
import Testing
@testable import MaterialPlane

@MainActor
struct ImportProgressTests {
    /// Folder of 5etools data, removed when the test is done with it.
    private let folderURL = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)

    /// Store in memory that the tests import into.
    private let modelContainer: ModelContainer

    /// Write a folder holding the data of the importer tests.
    init() throws {
        modelContainer = try ModelContainer(
            for: OriginIndex.self,
            SourceIndex.self,
            EntityIndex.self,
            MapIndex.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true),
        )

        try ImporterTests.writeData(to: folderURL)
    }

    /// Returns an importer of a catalog of the folder.
    /// - Parameter sources: Sources that the catalog offers.
    /// - Returns: Importer into the store of the tests.
    private func importer(sources: [Source] = [ImporterTests.xmm]) -> Importer {
        Importer(
            catalog: Catalog(origin: .folder(folderURL, version: "2.42.0"), sources: sources),
            librarian: Librarian(modelContainer: modelContainer),
            curator: Curator(directory: folderURL.appending(path: "Artwork", directoryHint: .isDirectory)),
        )
    }

    @Test
    func `batch(importing:from:) finds the batch importing a source`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()
        let url = try #require(URL(string: "http://127.0.0.1:5050"))

        let batch = importProgress.run(Manifest(sources: ["XMM"]), with: importer())
        #expect(importProgress.batch(importing: "XMM", from: batch.origin)?.id == batch.id)
        #expect(importProgress.batch(importing: "XPHB", from: batch.origin) == nil)
        #expect(importProgress.batch(importing: "XMM", from: .site(url)) == nil)

        await batch.task.value
        #expect(importProgress.batch(importing: "XMM", from: batch.origin) == nil)
    }

    @Test
    func `batch(importing:from:) leaves out a batch that failed`() async {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()

        let batch = importProgress.run(Manifest(sources: ["XMM"]), with: importer(sources: []))
        await batch.task.value

        #expect(importProgress.batches.map(\.id) == [batch.id])
        #expect(importProgress.batch(importing: "XMM", from: batch.origin) == nil)
    }

    @Test
    func `run(_:with:) lists a batch while it runs`() async {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()

        let batch = importProgress.run(Manifest(sources: ["XMM"]), with: importer())
        #expect(importProgress.batches.map(\.id) == [batch.id])
        #expect(batch.manifest.sources == ["XMM"])
        #expect(batch.origin == .folder(folderURL, version: "2.42.0"))
        #expect(batch.error == nil)

        await batch.task.value
    }

    @Test
    func `run(_:with:) names the sources chosen, in the order of their catalog`() async {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()
        let importer = importer(sources: [ImporterTests.xmm, ImporterTests.phb, ImporterTests.mm])

        var manifest = Manifest(sources: ["MM", "XMM", "TCE"])
        manifest.requirements = ["MM": ["PHB"]]
        let batch = importProgress.run(manifest, with: importer)
        #expect(batch.names == [ImporterTests.xmm.name, ImporterTests.mm.name, "TCE"])

        importProgress.cancel(batch)
        await batch.task.value
    }

    @Test
    func `run(_:with:) removes a batch that finishes`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()

        let batch = importProgress.run(Manifest(sources: ["XMM"]), with: importer())
        await batch.task.value

        #expect(importProgress.batches.isEmpty)
        #expect(batch.progress.fractionCompleted == 1)
        #expect(try ModelContext(modelContainer).fetchCount(SourceIndex.fetchDescriptorForImported()) == 1)
    }

    @Test
    func `run(_:with:) keeps a batch that fails, with its error`() async {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()

        let batch = importProgress.run(Manifest(sources: ["XMM"]), with: importer(sources: []))
        await batch.task.value

        #expect(importProgress.batches.map(\.id) == [batch.id])
        #expect(importProgress.batches.first?.error as? ImporterError == .unlisted("XMM"))
    }

    @Test
    func `cancel(_:) removes a batch, which imports nothing`() async throws {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()

        let batch = importProgress.run(Manifest(sources: ["XMM"]), with: importer())
        importProgress.cancel(batch)
        await batch.task.value

        #expect(importProgress.batches.isEmpty)
        #expect(try ModelContext(modelContainer).fetchCount(SourceIndex.fetchDescriptorForImported()) == 0)
    }

    @Test
    func `dismiss(_:) removes a batch that failed`() async {
        defer { try? FileManager.default.removeItem(at: folderURL) }
        let importProgress = ImportProgress()

        let batch = importProgress.run(Manifest(sources: ["XMM"]), with: importer(sources: []))
        await batch.task.value
        importProgress.dismiss(batch)

        #expect(importProgress.batches.isEmpty)
    }
}
