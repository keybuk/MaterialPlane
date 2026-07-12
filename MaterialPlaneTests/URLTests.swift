//
//  URLTests.swift
//  FifthEdition
//
//  Created by Scott James Remnant on 4/6/26.
//

import Foundation
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

struct FileHandleDigestTests {
    @Test
    func `sha 256`() throws {
        #expect(try FileHandle(forReadingFrom: Resource["map-winter-camp-day-23x16", extension: "webp"])
            .sha256().digestString == "sha256:ed25f2600233282036bd5ae5e698257dbfed00176a127cf3f6244386584f7d94")
    }
}

struct URLContentTypeTests {
    @Test
    func `contentType for file based on data`() throws {
        #expect(try Resource["map-winter-camp-day-23x16", extension: "webp"].contentType == UTType.webP)
    }

    @Test
    func `contentType for file based on filename`() {
        #expect(URL(filePath: "test.png").contentType == UTType.png)
    }
}

struct URLFileTests {
    @Test
    func `file path`() throws {
        let url = try Resource["map-winter-camp-day-23x16", extension: "webp"]
        #expect(url.filePath == url.standardizedFileURL.path(percentEncoded: false))
    }

    @Test
    func `isDescendant(of:)`() throws {
        let url = try Resource["map-winter-camp-day-23x16", extension: "webp"]
        #expect(url.isDescendant(of: url.deletingLastPathComponent()))
    }

    @Test
    func `isDescendant(of:) returns false when not`() throws {
        let url = try Resource["map-winter-camp-day-23x16", extension: "webp"]
        #expect(url.isDescendant(of: URL.desktopDirectory) == false)
    }
}

struct URLSessionDownloadTests {
    static let exampleZipDigest = "sha256:0379aacbd3c3552c15843dac8705d9b27e6751b2dbd3262ccfe40d993ce0d07c"

    @Test
    func `download(from:into:)`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        let sourceURL = try Resource["example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        let response = try await URLSession.shared.download(from: sourceURL, into: targetURL)
        #expect(response != nil)

        try #require(targetURL.checkResourceIsReachable() == true)

        // Verify the digest to make sure it downloaded the file.
        #expect(try FileHandle(forReadingFrom: targetURL).sha256().digestString == Self.exampleZipDigest)
    }

    @Test
    func `download(from:into:) overwrites existing file`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        // Place a copy of the wrong resource at the target URL.
        let sourceURL = try Resource["example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        try FileManager.default.copyItem(at: Resource["bad_example", extension: "zip"], to: targetURL)

        let response = try await URLSession.shared.download(from: sourceURL, into: targetURL)
        #expect(response != nil)

        // Verify the digest is correct, meaning the wrong file was replaced by the right one.
        #expect(try FileHandle(forReadingFrom: targetURL).sha256().digestString == Self.exampleZipDigest)
    }

    @Test
    func `download(from:into:) throws error if download fails`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        // Download from a URL that doesn't exist.
        let sourceURL = try Resource["example", extension: "zip"]
        let downloadURL = targetDirectory.appending(component: UUID().uuidString, directoryHint: .notDirectory)
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        let error = await #expect(throws: URLError.self) {
            try await URLSession.shared.download(from: downloadURL, into: targetURL)
        }
        #expect(error?.code == .fileDoesNotExist)
    }

    @Test
    func `download(from:into:) reports progress`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        let sourceURL = try Resource["example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        var progressReports: [(Int64, Int64)] = []
        _ = try await URLSession.shared.download(from: sourceURL, into: targetURL) { bytesRead, bytesExpected in
            progressReports.append((bytesRead, bytesExpected))
        }

        // Expect to have progress reports, where the second argument is the same each time, and the first argument
        // increases in magnitude.
        #expect(!progressReports.isEmpty)
        #expect(progressReports.dropFirst().allSatisfy { $0.1 == progressReports.first?.1 })
        #expect(zip(progressReports, progressReports.dropFirst()).allSatisfy { $0.0 < $1.0 })
    }

    @Test
    func `download(from:into:digest:)`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        let sourceURL = try Resource["example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        let response = try await URLSession.shared.download(from: sourceURL,
                                                            into: targetURL,
                                                            digest: Self.exampleZipDigest)
        #expect(response != nil)

        try #require(targetURL.checkResourceIsReachable() == true)

        // Verify the digest to make sure it downloaded the file.
        #expect(try FileHandle(forReadingFrom: targetURL).sha256().digestString == Self.exampleZipDigest)
    }

    @Test
    func `download(from:into:digest:) skips downloading if the file already exists`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        // Place a copy of the resource with the correct digest at the target URL, and then give the wrong resource so
        // we can see if we skipped downloading.
        let sourceURL = try Resource["example", extension: "zip"]
        let downloadURL = try Resource["bad_example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        try FileManager.default.copyItem(at: sourceURL, to: targetURL)

        let response = try await URLSession.shared.download(from: downloadURL,
                                                            into: targetURL,
                                                            digest: Self.exampleZipDigest)
        #expect(response == nil)

        // Verify the digest is correct, meaning the download of the wrong resource didn't happen.
        #expect(try FileHandle(forReadingFrom: targetURL).sha256().digestString == Self.exampleZipDigest)
    }

    @Test
    func `download(from:into:digest:) re-downloads if the file exists with wrong digest`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        // Place a copy of the wrong resource at the target URL.
        let sourceURL = try Resource["example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        try FileManager.default.copyItem(at: Resource["bad_example", extension: "zip"], to: targetURL)

        let response = try await URLSession.shared.download(from: sourceURL,
                                                            into: targetURL,
                                                            digest: Self.exampleZipDigest)
        #expect(response != nil)

        // Verify the digest is correct, meaning the wrong file was replaced by the right one.
        #expect(try FileHandle(forReadingFrom: targetURL).sha256().digestString == Self.exampleZipDigest)
    }

    @Test
    func `download(from:into:digest:) reports validation and progress`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        // Place a copy of the wrong resource at the target URL.
        let sourceURL = try Resource["example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        try FileManager.default.copyItem(at: Resource["bad_example", extension: "zip"], to: targetURL)

        var progressReports: [(Int64, Int64)] = []
        var validationReport: Int?
        _ = try await URLSession.shared.download(from: sourceURL,
                                                 into: targetURL,
                                                 digest: Self.exampleZipDigest)
        { bytesRead, bytesExpected in
            progressReports.append((bytesRead, bytesExpected))
        } validating: {
            validationReport = progressReports.count
        }

        // Expect to have progress reports, where the second argument is the same each time, and the first argument
        // increases in magnitude.
        #expect(!progressReports.isEmpty)
        #expect(progressReports.dropFirst().allSatisfy { $0.1 == progressReports.first?.1 })
        #expect(zip(progressReports, progressReports.dropFirst()).allSatisfy { $0.0 < $1.0 })

        // Expect that the validaton report occurred before any progress reports.
        #expect(validationReport != nil)
        #expect(validationReport == 0)
    }

    @Test
    func `download(from:into:digest:) throws error if download has wrong digest`() async throws {
        let targetDirectory = try FileManager.default.url(for: .itemReplacementDirectory,
                                                          in: .userDomainMask,
                                                          appropriateFor: FileManager.default.temporaryDirectory,
                                                          create: true)
        defer { try? FileManager.default.removeItem(at: targetDirectory) }

        // Use the wrong resource when downloading.
        let sourceURL = try Resource["example", extension: "zip"]
        let downloadURL = try Resource["bad_example", extension: "zip"]
        let targetURL = targetDirectory.appending(component: sourceURL.lastPathComponent, directoryHint: .notDirectory)

        await #expect(throws: URLSession.DownloadError.digestMismatch) {
            try await URLSession.shared.download(from: downloadURL,
                                                 into: targetURL,
                                                 digest: Self.exampleZipDigest)
        }
    }
}
