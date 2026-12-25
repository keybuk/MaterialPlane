//
//  OriginTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct OriginTests {
    static let images = GitHubRepository(owner: "octocat", name: "Hello-Images")
    static let repository = GitHubRepository(owner: "octocat", name: "Hello-World")

    @Test
    func `isImmutable is true only of a repository at a release`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        #expect(Origin.repository(Self.repository, images: Self.images, tag: "v2.42.0").isImmutable)
        #expect(!Origin.homebrewRepository(Self.repository, branch: "master").isImmutable)
        #expect(!Origin.homebrewFile(url).isImmutable)
        #expect(!Origin.folder(url).isImmutable)
        #expect(!Origin.site(url).isImmutable)
    }

    @Test
    func `dataURL(path:) of a folder is inside the folder`() {
        let folderURL = URL(filePath: "/Users/Shared/5etools", directoryHint: .isDirectory)
        let url = Origin.folder(folderURL).dataURL(path: "data/books.json")
        #expect(url?.path(percentEncoded: false) == "/Users/Shared/5etools/data/books.json")
    }

    @Test
    func `dataURL(path:) of a Homebrew file is nil`() throws {
        let fileURL = try #require(URL(string: "https://example.com/Scarlet%20Citadel.json"))
        #expect(Origin.homebrewFile(fileURL).dataURL(path: "_generated/index-meta.json") == nil)
    }

    @Test
    func `dataURL(path:) of a Homebrew repository is read at its branch`() {
        let url = Origin.homebrewRepository(Self.repository, branch: "master")
            .dataURL(path: "_generated/index-meta.json")
        #expect(url?
            .absoluteString ==
            "https://raw.githubusercontent.com/octocat/Hello-World/master/_generated/index-meta.json")
    }

    @Test
    func `dataURL(path:) of a repository is read at its tag`() {
        let url = Origin.repository(Self.repository, images: Self.images, tag: "v2.42.0")
            .dataURL(path: "data/books.json")
        #expect(url?.absoluteString == "https://raw.githubusercontent.com/octocat/Hello-World/v2.42.0/data/books.json")
    }

    @Test
    func `dataURL(path:) of a site is under its address`() throws {
        let siteURL = try #require(URL(string: "http://127.0.0.1:5050"))
        let url = Origin.site(siteURL).dataURL(path: "data/books.json")
        #expect(url?.absoluteString == "http://127.0.0.1:5050/data/books.json")
    }

    @Test
    func `imageURL(path:) of a folder is inside its images`() {
        let folderURL = URL(filePath: "/Users/Shared/5etools", directoryHint: .isDirectory)
        let url = Origin.folder(folderURL).imageURL(path: "bestiary/tokens/MM/Goblin.webp")
        #expect(url?.path(percentEncoded: false) == "/Users/Shared/5etools/img/bestiary/tokens/MM/Goblin.webp")
    }

    @Test
    func `imageURL(path:) of Homebrew is nil`() throws {
        let fileURL = try #require(URL(string: "https://example.com/Scarlet%20Citadel.json"))
        #expect(Origin.homebrewFile(fileURL).imageURL(path: "bestiary/tokens/MM/Goblin.webp") == nil)
        #expect(Origin.homebrewRepository(Self.repository, branch: "master")
            .imageURL(path: "bestiary/tokens/MM/Goblin.webp") == nil)
    }

    @Test
    func `imageURL(path:) of a repository is read from its images at the same tag`() {
        let url = Origin.repository(Self.repository, images: Self.images, tag: "v2.42.0")
            .imageURL(path: "bestiary/tokens/MM/Goblin.webp")
        #expect(url?
            .absoluteString ==
            "https://raw.githubusercontent.com/octocat/Hello-Images/v2.42.0/bestiary/tokens/MM/Goblin.webp")
    }

    @Test
    func `imageURL(path:) of a site is under its images`() throws {
        let siteURL = try #require(URL(string: "http://127.0.0.1:5050"))
        let url = Origin.site(siteURL).imageURL(path: "bestiary/tokens/MM/Goblin.webp")
        #expect(url?.absoluteString == "http://127.0.0.1:5050/img/bestiary/tokens/MM/Goblin.webp")
    }

    @Test(arguments: [
        Origin.folder(URL(filePath: "/Users/Shared/5etools")),
        Origin.homebrewFile(URL(filePath: "/Users/Shared/Scarlet Citadel.json")),
        Origin.homebrewRepository(GitHubRepository(owner: "octocat", name: "Hello-World"), branch: "master"),
        Origin.repository(
            GitHubRepository(owner: "octocat", name: "Hello-World"),
            images: GitHubRepository(owner: "octocat", name: "Hello-Images"),
            tag: "v2.42.0",
        ),
        Origin.site(URL(filePath: "/5etools")),
    ])
    func `decodes as it was encoded`(origin: Origin) throws {
        let data = try JSONEncoder().encode(origin)
        #expect(try JSONDecoder().decode(Origin.self, from: data) == origin)
    }
}
