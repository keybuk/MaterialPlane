//
//  Origin+AddressTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct OriginAddressTests {
    /// Answer the requests for the releases of a repository with those of a resource.
    /// - Parameters:
    ///   - repository: Repository whose releases are asked for.
    ///   - resource: Name of the resource holding the releases.
    /// - Throws: An error if the resource can't be read.
    private func stub(_ repository: GitHubRepository, resource: String) throws {
        try StubURLProtocol.stub(
            GitHubRelease.urlFor(owner: repository.owner, name: repository.name),
            .init(body: Data(contentsOf: URL.resource(resource, extension: "json"))),
        )
    }

    @Test(arguments: ["", "/tree/main", ".git", ".git/"])
    func `init(address:urlSession:) of a repository is at its latest release, with its images`(
        ending: String,
    ) async throws {
        let repository = GitHubRepository(owner: UUID().uuidString, name: "5etools-src")
        let images = GitHubRepository(owner: repository.owner, name: "5etools-img")
        try stub(repository, resource: "5etools-src")
        try stub(images, resource: "5etools-img")

        let origin = try await Origin(
            address: " https://github.com/\(repository.owner)/5etools-src\(ending) ",
            urlSession: StubURLProtocol.urlSession(),
        )
        #expect(origin == .repository(repository, images: images, tag: "v1"))
    }

    @Test
    func `init(address:urlSession:) throws for a repository whose images have no release`() async throws {
        let repository = GitHubRepository(owner: UUID().uuidString, name: "Hello-World")
        let images = GitHubRepository(owner: repository.owner, name: "Hello-World-img")
        try stub(repository, resource: "5etools-src")
        try stub(images, resource: "releases")

        await #expect(throws: Origin.AddressError.noRelease) {
            _ = try await Origin(
                address: "https://github.com/\(repository.owner)/Hello-World",
                urlSession: StubURLProtocol.urlSession(),
            )
        }
    }

    @Test
    func `init(address:urlSession:) of any other address is a site`() async throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050/"))

        let origin = try await Origin(address: "http://127.0.0.1:5050/", urlSession: StubURLProtocol.urlSession())
        #expect(origin == .site(url))
    }

    @Test
    func `init(address:urlSession:) of a path is a folder`() async throws {
        let origin = try await Origin(address: "/Users/Shared/5etools", urlSession: StubURLProtocol.urlSession())
        #expect(origin == .folder(URL(filePath: "/Users/Shared/5etools", directoryHint: .isDirectory)))
    }

    @Test(arguments: ["", "5etools", "ftp://example.com/5etools", "https://github.com/octocat"])
    func `init(address:urlSession:) throws for an address it can't read`(address: String) async {
        await #expect(throws: Origin.AddressError.invalid) {
            _ = try await Origin(address: address, urlSession: StubURLProtocol.urlSession())
        }
    }

    @Test
    func `displayString of a site is its address without the scheme`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050/"))
        #expect(Origin.site(url).displayString == "127.0.0.1:5050")

        let pathURL = try #require(URL(string: "https://example.com/5etools/"))
        #expect(Origin.site(pathURL).displayString == "example.com/5etools")
    }

    @Test
    func `displayString of a folder is its path`() {
        let origin = Origin.folder(URL(filePath: "/Users/Shared/5etools", directoryHint: .isDirectory))
        #expect(origin.displayString == "/Users/Shared/5etools")
    }

    @Test
    func `displayString of a repository is its address on GitHub`() {
        let repository = GitHubRepository(owner: "5etools-mirror-3", name: "5etools-src")
        let images = GitHubRepository(owner: "5etools-mirror-3", name: "5etools-img")
        let origin = Origin.repository(repository, images: images, tag: "v2.42.0")
        #expect(origin.displayString == "github.com/5etools-mirror-3/5etools-src")
        #expect(Origin.homebrewRepository(repository, branch: "master").displayString == origin.displayString)
    }

    @Test
    func `displayString of a Homebrew file is its path, or its address without the scheme`() throws {
        let url = try #require(URL(string: "https://example.com/brew/Creatures.json"))
        #expect(Origin.homebrewFile(url).displayString == "example.com/brew/Creatures.json")
        #expect(Origin.homebrewFile(URL(filePath: "/Users/Shared/Creatures.json")).displayString
            == "/Users/Shared/Creatures.json")
    }

    @Test(arguments: [Origin.AddressError.invalid, .noRelease])
    func `errorDescription says what is wrong with the address`(error: Origin.AddressError) throws {
        let errorDescription = try #require(error.errorDescription)
        #expect(!errorDescription.isEmpty)
        #expect(error.localizedDescription == errorDescription)
    }
}
