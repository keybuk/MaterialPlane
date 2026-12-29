//
//  ReleaseImporterTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 4/9/26.
//

import Foundation
import SwiftData
import Synchronization
import Testing
import UniformTypeIdentifiers
@testable import MaterialPlane

private final class MockURLProtocol: URLProtocol {
    static let responses = Mutex<[URL: (UTType, Data)]?>(nil)

    enum Response {
        case resource
        case release(GitHubRelease)
        case error
    }

    static func setResponses(source: Response = .resource, image: Response = .resource) throws {
        var responses: [URL: (UTType, Data)] = [:]

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        let sourceURL = GitHubRelease.urlFor(
            owner: ReleaseImporter.repositoryOwner,
            name: ReleaseImporter.sourceRepository,
        )
        switch source {
        case .resource:
            responses[sourceURL] = try (
                UTType.json,
                Data(contentsOf: URL.resource("5etools-src", extension: "json")),
            )
        case let .release(release):
            responses[sourceURL] = try (
                UTType.json,
                encoder.encode([release]),
            )
        case .error:
            break
        }

        let imageURL = GitHubRelease.urlFor(
            owner: ReleaseImporter.repositoryOwner,
            name: ReleaseImporter.imagesRepository,
        )
        switch image {
        case .resource:
            responses[imageURL] = try (
                UTType.json,
                Data(contentsOf: URL.resource("5etools-img", extension: "json")),
            )
        case let .release(release):
            responses[imageURL] = try (
                UTType.json,
                encoder.encode([release]),
            )
        case .error:
            break
        }

        MockURLProtocol.responses.withLock { $0 = responses }
    }

    static func urlSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        if let url = request.url { !url.isFileURL && responses.withLock { $0 != nil } } else { false }
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        if let (contentType, data) = MockURLProtocol.responses.withLock({ $0?[url] }),
           let response = HTTPURLResponse(url: url,
                                          statusCode: 200,
                                          httpVersion: nil,
                                          headerFields: ["Content-Type": contentType.identifier])
        {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } else if let response = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil) {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data())
            client?.urlProtocolDidFinishLoading(self)
        } else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
        }
    }

    override func stopLoading() {}
}

@Suite(.serialized)
struct ReleaseImporterTests {
    struct ImporterCheckForUpdateTests {
        @Test
        func `checkForUpdate() with nothing imported`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            try MockURLProtocol.setResponses()

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == nil)
            #expect(latestName == "v1")
        }

        @Test
        func `checkForUpdate() with older import`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.name = "v0.1"
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
                modelContainer.mainContext.insert(contentIndex)

                try modelContainer.mainContext.save()
            }

            try MockURLProtocol.setResponses()

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == "v0.1")
            #expect(latestName == "v1")
        }

        @Test
        func `checkForUpdate() with import in an older format`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.format = ContentIndex.currentFormat - 1
                modelContainer.mainContext.insert(contentIndex)

                try modelContainer.mainContext.save()
            }

            try MockURLProtocol.setResponses()

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == nil)
            #expect(latestName == sourceRelease.name)
        }

        @Test
        func `checkForUpdate() with existing import`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.name = "v0.1"
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
                modelContainer.mainContext.insert(contentIndex)

                let existingContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                                     imageRelease: imageRelease))
                existingContentIndex.isImported = true
                existingContentIndex.shouldImport = true
                modelContainer.mainContext.insert(existingContentIndex)

                try modelContainer.mainContext.save()
            }

            try MockURLProtocol.setResponses()

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == "v1")
            #expect(latestName == nil)
        }

        @Test
        func `checkForUpdate() with deferred import`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.name = "v0.1"
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
                modelContainer.mainContext.insert(contentIndex)

                let deferredContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                                     imageRelease: imageRelease))
                modelContainer.mainContext.insert(deferredContentIndex)

                try modelContainer.mainContext.save()
            }

            try MockURLProtocol.setResponses()

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == "v0.1")
            #expect(latestName == "v1")
        }

        @Test
        func `checkForUpdate() with declined import`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.name = "v0.1"
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
                modelContainer.mainContext.insert(contentIndex)

                let declinedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                                     imageRelease: imageRelease))
                declinedContentIndex.shouldImport = false
                modelContainer.mainContext.insert(declinedContentIndex)

                try modelContainer.mainContext.save()
            }

            try MockURLProtocol.setResponses()

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == "v0.1")
            #expect(latestName == nil)
        }

        @Test
        func `checkForUpdate() with failed import`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.name = "v0.1"
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
                modelContainer.mainContext.insert(contentIndex)

                let failedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                                   imageRelease: imageRelease))
                failedContentIndex.isImported = false
                failedContentIndex.shouldImport = true
                modelContainer.mainContext.insert(failedContentIndex)

                try modelContainer.mainContext.save()
            }

            try MockURLProtocol.setResponses()

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == "v0.1")
            #expect(latestName == nil)
        }

        @Test
        func `checkForUpdate() with error`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.name = "v0.1"
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
                modelContainer.mainContext.insert(contentIndex)

                try modelContainer.mainContext.save()
            }

            try MockURLProtocol.setResponses(source: .error, image: .error)

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == "v0.1")
            #expect(latestName == nil)
        }

        @Test
        func `checkForUpdate() with mismatched source and image release names`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = await ReleaseImporter(modelContainer: modelContainer,
                                                 activities: Activities(),
                                                 urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            var imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            try await MainActor.run {
                let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                             imageRelease: imageRelease))
                contentIndex.name = "v0.1"
                contentIndex.isImported = true
                contentIndex.shouldImport = true
                contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
                modelContainer.mainContext.insert(contentIndex)

                try modelContainer.mainContext.save()
            }

            imageRelease.name = "v0.2"

            try MockURLProtocol.setResponses(source: .resource, image: .release(imageRelease))

            let (currentName, latestName) = try await importer.checkForUpdate()
            #expect(currentName == "v0.1")
            #expect(latestName == nil)
        }
    }

    @MainActor
    struct ImporterSkipImportTests {
        @Test
        func `skipImport()`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = ReleaseImporter(modelContainer: modelContainer,
                                           activities: Activities(),
                                           urlSession: MockURLProtocol.urlSession())

            let sourceRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
            let imageRelease = try #require(await GitHubRelease
                .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

            let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                         imageRelease: imageRelease))
            contentIndex.name = "v0.1"
            contentIndex.isImported = true
            contentIndex.shouldImport = true
            contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
            modelContainer.mainContext.insert(contentIndex)

            let declinedContentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                                 imageRelease: imageRelease))
            declinedContentIndex.name = "v0.2"
            declinedContentIndex.shouldImport = false
            declinedContentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
            modelContainer.mainContext.insert(declinedContentIndex)

            try modelContainer.mainContext.save()

            try MockURLProtocol.setResponses()

            try #require(await importer.checkForUpdate() == ("v0.1", sourceRelease.name))

            try await importer.skipRelease()

            // Check that the ContentIndex was created and marked as declined, and the previous declined removed.
            let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
            #expect(contentIndexes.count == 2)
            #expect(contentIndexes[0].name == sourceRelease.name)
            #expect(contentIndexes[0].isImported == false)
            #expect(contentIndexes[0].shouldImport == false)

            #expect(contentIndexes[1].name == "v0.1")
            #expect(contentIndexes[1].isImported == true)
            #expect(contentIndexes[1].shouldImport == true)
        }
    }

    @MainActor
    struct ImporterImportContentTests {
        private var releases: (GitHubRelease, GitHubRelease) {
            get async throws {
                var sourceRelease = try #require(await GitHubRelease
                    .releasesFrom(url: URL.resource("5etools-src", extension: "json")).first)
                var imageRelease = try #require(await GitHubRelease
                    .releasesFrom(url: URL.resource("5etools-img", extension: "json")).first)

                let name = UUID().uuidString

                sourceRelease.name = name
                for idx in sourceRelease.assets.indices {
                    let pathExtension = sourceRelease.assets[idx].browserDownloadURL.pathExtension
                    sourceRelease.assets[idx].name = "src-\(name).\(pathExtension)"
                    sourceRelease.assets[idx].browserDownloadURL = try URL.resource(
                        "5etools-src",
                        extension: pathExtension,
                    )
                }

                imageRelease.name = name
                for idx in imageRelease.assets.indices {
                    let pathExtension = imageRelease.assets[idx].browserDownloadURL.pathExtension
                    imageRelease.assets[idx].name = "img-\(name).\(pathExtension)"
                    imageRelease.assets[idx].browserDownloadURL = try URL.resource(
                        "5etools-img",
                        extension: pathExtension,
                    )
                }

                try MockURLProtocol.setResponses(source: .release(sourceRelease), image: .release(imageRelease))

                return (sourceRelease, imageRelease)
            }
        }

        @Test
        func `importContent()`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = ReleaseImporter(modelContainer: modelContainer,
                                           activities: Activities(),
                                           urlSession: MockURLProtocol.urlSession())
            let (sourceRelease, imageRelease) = try await releases

            let contentIndex = try #require(ContentIndex(sourceRelease: sourceRelease,
                                                         imageRelease: imageRelease))
            contentIndex.name = "v0.1"
            contentIndex.isImported = true
            contentIndex.shouldImport = true
            contentIndex.createdAt = sourceRelease.createdAt.addingTimeInterval(-86400)
            modelContainer.mainContext.insert(contentIndex)

            try modelContainer.mainContext.save()

            try #require(await importer.checkForUpdate() == (contentIndex.name, sourceRelease.name))

            try await importer.importContent()

            // Check that the ContentIndex was created and marked as imported, and the old content removed.
            let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
            #expect(contentIndexes.count == 1)
            #expect(contentIndexes[0].name == sourceRelease.name)
            #expect(contentIndexes[0].isImported == true)

            // Check that creatures were imported with their tokens.
            #expect(contentIndexes[0].creatureIndexes.count == 1)
            #expect(try contentIndexes[0].creatureIndexes[0].creature.tokenURL?.checkResourceIsReachable() == true)

            // Check that the cached downloads are gone.
            for asset in sourceRelease.assets + imageRelease.assets {
                #expect(throws: NSError.self) {
                    try asset.cacheURL.checkResourceIsReachable()
                }
            }

            #expect(throws: NSError.self) {
                try imageRelease.recombinedURL.checkResourceIsReachable()
            }
        }

        @Test
        func `importContent() again for import in an older format`() async throws {
            let modelContainer = try ModelContainer(for: ContentIndex.self,
                                                    CreatureIndex.self,
                                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let importer = ReleaseImporter(modelContainer: modelContainer,
                                           activities: Activities(),
                                           urlSession: MockURLProtocol.urlSession())
            let (sourceRelease, imageRelease) = try await releases

            try #require(await importer.checkForUpdate() == (nil, sourceRelease.name))
            try await importer.importContent()

            // Mark the import as an older format.
            let oldContentIndex = try #require(try modelContainer.mainContext
                .fetch(ContentIndex.fetchDescriptorForCurrent()).first)
            oldContentIndex.format = ContentIndex.currentFormat - 1
            try modelContainer.mainContext.save()

            // The tokens are already in place, so the image archive must not be downloaded.
            var missingImageRelease = imageRelease
            for idx in missingImageRelease.assets.indices {
                missingImageRelease.assets[idx].browserDownloadURL = URL(filePath: "/nonexistent")
                    .appending(path: missingImageRelease.assets[idx].name)
            }
            try MockURLProtocol.setResponses(source: .release(sourceRelease), image: .release(missingImageRelease))

            try #require(await importer.checkForUpdate() == (nil, sourceRelease.name))
            try await importer.importContent()

            // Check that the content was imported again in the current format, and the older format removed.
            let contentIndexes = try modelContainer.mainContext.fetch(ContentIndex.fetchDescriptorForAll())
            #expect(contentIndexes.count == 1)
            #expect(contentIndexes[0].name == sourceRelease.name)
            #expect(contentIndexes[0].isImported == true)
            #expect(contentIndexes[0].format == ContentIndex.currentFormat)

            // Check that creatures were imported with their tokens.
            #expect(contentIndexes[0].creatureIndexes.count == 1)
            #expect(try contentIndexes[0].creatureIndexes[0].creature.tokenURL?.checkResourceIsReachable() == true)
        }
    }
}
