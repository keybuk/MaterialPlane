//
//  SourceIndex+UpdateTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import Foundation
import SwiftData
import Testing
@testable import MaterialPlane

struct SourceIndexUpdateTests {
    static let origin = Origin.site(URL(filePath: "/5etools"))
    static let xmf = Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core))

    /// Context of an empty store in memory, which keeps the source of each test.
    private let modelContext: ModelContext

    /// Create the suite with a store of its own for each test.
    /// - Throws: An error if the store can't be made.
    init() throws {
        modelContext = try ModelContext(LibrarianTests.modelContainer())
    }

    /// Returns a source imported from the origin, which is at a version.
    /// - Parameter version: Version of the catalog the source was imported from.
    /// - Returns: Index of the source.
    /// - Throws: An error if the source or the origin can't be encoded.
    private func importedSource(version: String?) throws -> SourceIndex {
        let originIndex = try OriginIndex(Self.origin.with(version: version))
        let sourceIndex = try SourceIndex(Self.xmf, version: version)
        modelContext.insert(originIndex)
        sourceIndex.originIndex = originIndex
        sourceIndex.isImported = true
        return sourceIndex
    }

    @Test
    func `hasUpdate is whether the catalog is of another version than the source`() throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        let originIndex = try #require(sourceIndex.originIndex)
        #expect(!sourceIndex.hasUpdate)

        originIndex.originData = try JSONEncoder().encode(Self.origin.with(version: "2.43.0"))
        #expect(sourceIndex.hasUpdate)
    }

    @Test
    func `hasUpdate(in:update:) is false for the catalog the source was imported from`() throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        let catalog = Catalog(origin: Self.origin.with(version: "2.42.0"), sources: [Self.xmf])
        #expect(!sourceIndex.hasUpdate(in: catalog, update: nil))
    }

    @Test
    func `hasUpdate(in:update:) is true for a catalog of another version`() throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        let catalog = Catalog(origin: Self.origin.with(version: "2.43.0"), sources: [Self.xmf])
        #expect(sourceIndex.hasUpdate(in: catalog, update: nil))
    }

    @Test
    func `hasUpdate(in:update:) is true for the catalog of another origin at a later version`() throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        let catalog = Catalog(origin: .site(URL(filePath: "/other"), version: "2.42.1"), sources: [Self.xmf])
        #expect(sourceIndex.hasUpdate(in: catalog, update: nil))
    }

    @Test(arguments: ["2.42.0", "2.41.9", nil])
    func `hasUpdate(in:update:) is false for another origin that isn't later`(version: String?) throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        let catalog = Catalog(origin: .site(URL(filePath: "/other"), version: version), sources: [Self.xmf])
        #expect(!sourceIndex.hasUpdate(in: catalog, update: nil))
    }

    @Test
    func `hasUpdate(in:update:) is true for the catalog of another origin with a later release`() throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        let catalog = Catalog(origin: .site(URL(filePath: "/other"), version: "2.42.0"), sources: [Self.xmf])
        #expect(!sourceIndex.hasUpdate(in: catalog, update: nil))
        #expect(sourceIndex.hasUpdate(in: catalog, update: .site(URL(filePath: "/other"), version: "2.42.1")))
    }

    @Test
    func `hasUpdate(in:update:) is true when the catalog can be updated to a newer version`() throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        sourceIndex.originIndex?.updateData = try JSONEncoder().encode(Self.origin.with(version: "2.43.0"))
        let catalog = Catalog(origin: Self.origin.with(version: "2.42.0"), sources: [Self.xmf])
        #expect(sourceIndex.hasUpdate(in: catalog, update: nil))
    }

    @Test
    func `hasUpdate(in:update:) is true for a source imported in an older format`() throws {
        let sourceIndex = try importedSource(version: "2.42.0")
        sourceIndex.format = SourceIndex.currentFormat - 1
        let catalog = Catalog(origin: Self.origin.with(version: "2.42.0"), sources: [Self.xmf])
        #expect(sourceIndex.hasUpdate(in: catalog, update: nil))
    }

    @Test
    func `isOlder(than:) compares versions by their numbers`() throws {
        let sourceIndex = try importedSource(version: "2.9.0")
        #expect(sourceIndex.isOlder(than: "2.10.0"))
        #expect(!sourceIndex.isOlder(than: "2.9.0"))
        #expect(!sourceIndex.isOlder(than: "2.8.12"))
    }

    @Test
    func `isOlder(than:) is false without a version to compare`() throws {
        #expect(try !importedSource(version: "2.42.0").isOlder(than: nil))
        #expect(try !importedSource(version: nil).isOlder(than: "2.42.0"))
    }
}
