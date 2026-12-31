//
//  FileManager+StoreTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/31/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct FileManagerStoreTests {
    /// Directory of the test's own, removed when it ends.
    private let directory: URL

    init() throws {
        directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    @Test
    func `removeStore removes the store and the files beside it`() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let names = ["default.store", "default.store-shm", "default.store-wal"]
        for name in names {
            try Data("store".utf8).write(to: directory.appending(path: name))
        }

        FileManager.default.removeStore(at: directory.appending(path: "default.store"))

        for name in names {
            #expect(!FileManager.default.fileExists(atPath: directory.appending(path: name).filePath))
        }
    }

    @Test
    func `removeStore leaves other stores alone`() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let names = ["Library.store", "Library.store-shm", "Library.store-wal"]
        for name in names {
            try Data("store".utf8).write(to: directory.appending(path: name))
        }

        FileManager.default.removeStore(at: directory.appending(path: "default.store"))

        for name in names {
            #expect(FileManager.default.fileExists(atPath: directory.appending(path: name).filePath))
        }
    }
}
