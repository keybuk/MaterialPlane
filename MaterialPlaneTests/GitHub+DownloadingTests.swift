//
//  GitHub+DownloadingTests.swift
//  FifthEdition
//
//  Created by Scott James Remnant on 12/27/25.
//

import Foundation
import Synchronization
import Testing
@testable import MaterialPlane

final class URLProtocolMock: URLProtocol {
    static let responses = Mutex<[URL: Data]>([:])

    static func urlSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [Self.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with _: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else { return }

        let data = Self.responses.withLock { $0[url] }
        if let response = HTTPURLResponse(url: url,
                                          statusCode: data != nil ? 200 : 404,
                                          httpVersion: nil,
                                          headerFields: nil)
        {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data ?? Data())
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}
}

struct GitHubDownloadingTests {
    @Test
    func `urlFor(owner:name:)`() {
        let url = GitHubRelease.urlFor(owner: "octocat", name: "Hello-World")
        #expect(url == URL(string: "https://api.github.com/repos/octocat/Hello-World/releases")!)
    }

    @Test
    func `releasesFrom(url:) returns releases`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: Resource["releases", extension: "json"])
        let release = try #require(releases.first, "Missing release")
        #expect(release.name == "v1.0.0")

        let asset = try #require(release.assets.first, "Missing asset")
        #expect(asset.name == "example.zip")
    }

    @Test
    func `releasesFor(owner:name:) returns releases`() async throws {
        let testURL = try Resource["releases", extension: "json"]
        let testData = try Data(contentsOf: testURL)

        let url = GitHubRelease.urlFor(owner: "octocat", name: "Hello-World")
        URLProtocolMock.responses.withLock {
            $0[url] = testData
        }

        let releases = try await GitHubRelease.releasesFor(
            owner: "octocat",
            name: "Hello-World",
            urlSession: URLProtocolMock.urlSession(),
        )

        let release = try #require(releases.first, "Missing release")
        #expect(release.name == "v1.0.0")

        let asset = try #require(release.assets.first, "Missing asset")
        #expect(asset.name == "example.zip")
    }

    @Test
    func `releasesFor(owner:name:) throws error on 404`() async throws {
        let error = await #expect(throws: URLError.self) {
            try await GitHubRelease.releasesFor(
                owner: "octocat",
                name: "Goodbye-Stars",
                urlSession: URLProtocolMock.urlSession(),
            )
        }
        #expect(error?.code == .badServerResponse)
    }

    @Test
    func `latest returns latest release`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: Resource["releases", extension: "json"])
        let release = try #require(releases.latest)
        #expect(release.name == "v1.0.0")
    }

    @Test
    func `[name:] returns release from collection`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: Resource["releases", extension: "json"])
        let release = try #require(releases[name: "v1.0.0"])
        #expect(release.name == "v1.0.0")

        #expect(releases[name: "v2.0.0"] == nil)
    }

    @Test
    func `[contentType:] returns asset of content type from collection`() async throws {
        let releases = try await GitHubRelease.releasesFrom(url: Resource["releases", extension: "json"])
        let release = try #require(releases[name: "v1.0.0"])

        let asset = try #require(release.assets[contentType: "application/zip"])
        #expect(asset.name == "example.zip")

        #expect(release.assets[contentType: "image/png"] == nil)
    }
}
