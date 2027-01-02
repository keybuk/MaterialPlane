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
    func `version is that of 5etools, or the commit of a Homebrew repository`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        #expect(Origin.folder(url, version: "2.42.0").version == "2.42.0")
        #expect(Origin.site(url, version: "2.42.0").version == "2.42.0")
        #expect(Origin.homebrewFile(url).version == nil)

        let origin = Origin.repository(Self.repository, images: Self.images, tag: "v1", version: "2.42.0")
        #expect(origin.version == "2.42.0")
        #expect(Origin.homebrewRepository(Self.repository, branch: "master", commit: "7fd1a60").version == "7fd1a60")
    }

    @Test
    func `version is nil until the origin has been read`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        #expect(Origin.folder(url).version == nil)
        #expect(Origin.site(url).version == nil)
        #expect(Origin.repository(Self.repository, images: Self.images, tag: "v1").version == nil)
        #expect(Origin.homebrewRepository(Self.repository, branch: "master").version == nil)
    }

    @Test
    func `with(version:) is the same place at the version`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        #expect(Origin.folder(url).with(version: "2.42.0") == .folder(url, version: "2.42.0"))
        #expect(Origin.site(url, version: "2.42.0").with(version: "2.43.0") == .site(url, version: "2.43.0"))
        #expect(Origin.site(url, version: "2.42.0").with(version: nil) == .site(url))

        let origin = Origin.repository(Self.repository, images: Self.images, tag: "v1")
        #expect(
            origin.with(version: "2.42.0") ==
                .repository(Self.repository, images: Self.images, tag: "v1", version: "2.42.0"),
        )

        let homebrew = Origin.homebrewRepository(Self.repository, branch: "master")
        #expect(
            homebrew.with(version: "7fd1a60") ==
                .homebrewRepository(Self.repository, branch: "master", commit: "7fd1a60"),
        )
    }

    @Test
    func `with(version:) leaves a Homebrew file as it is`() throws {
        let url = try #require(URL(string: "https://example.com/Tower%20of%20Arrears.json"))
        #expect(Origin.homebrewFile(url).with(version: "2.42.0") == .homebrewFile(url))
    }

    @Test
    func `isSamePlace(as:) ignores the version and the release`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        #expect(Origin.folder(url, version: "2.42.0").isSamePlace(as: .folder(url, version: "2.43.0")))
        #expect(Origin.site(url).isSamePlace(as: .site(url, version: "2.43.0")))
        #expect(Origin.homebrewFile(url).isSamePlace(as: .homebrewFile(url)))

        let origin = Origin.repository(Self.repository, images: Self.images, tag: "v0", version: "2.42.0")
        #expect(origin.isSamePlace(as: .repository(Self.repository, images: Self.images, tag: "v1")))

        let homebrew = Origin.homebrewRepository(Self.repository, branch: "master", commit: "7fd1a60")
        #expect(homebrew.isSamePlace(as: .homebrewRepository(Self.repository, branch: "master")))
    }

    @Test
    func `isSamePlace(as:) is false for another place`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050"))
        let otherURL = try #require(URL(string: "http://127.0.0.1:5051"))
        #expect(!Origin.folder(url).isSamePlace(as: .folder(otherURL)))
        #expect(!Origin.folder(url).isSamePlace(as: .site(url)))
        #expect(!Origin.homebrewFile(url).isSamePlace(as: .folder(url)))

        let origin = Origin.repository(Self.repository, images: Self.images, tag: "v1")
        #expect(!origin.isSamePlace(as: .repository(Self.images, images: Self.images, tag: "v1")))
        #expect(!origin.isSamePlace(as: .homebrewRepository(Self.repository, branch: "master")))

        let homebrew = Origin.homebrewRepository(Self.repository, branch: "master")
        #expect(!homebrew.isSamePlace(as: .homebrewRepository(Self.repository, branch: "main")))
    }

    @Test
    func `dataURL(path:) of a folder is inside the folder`() {
        let folderURL = URL(filePath: "/Users/Shared/5etools", directoryHint: .isDirectory)
        let url = Origin.folder(folderURL).dataURL(path: "data/books.json")
        #expect(url?.path(percentEncoded: false) == "/Users/Shared/5etools/data/books.json")
    }

    @Test
    func `dataURL(path:) of a Homebrew file is nil`() throws {
        let fileURL = try #require(URL(string: "https://example.com/Tower%20of%20Arrears.json"))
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
        let url = Origin.folder(folderURL).imageURL(path: "bestiary/tokens/MF/Goblin.webp")
        #expect(url?.path(percentEncoded: false) == "/Users/Shared/5etools/img/bestiary/tokens/MF/Goblin.webp")
    }

    @Test
    func `imageURL(path:) of Homebrew is nil`() throws {
        let fileURL = try #require(URL(string: "https://example.com/Tower%20of%20Arrears.json"))
        #expect(Origin.homebrewFile(fileURL).imageURL(path: "bestiary/tokens/MF/Goblin.webp") == nil)
        #expect(Origin.homebrewRepository(Self.repository, branch: "master")
            .imageURL(path: "bestiary/tokens/MF/Goblin.webp") == nil)
    }

    @Test
    func `imageURL(path:) of a repository is read from its images at the same tag`() {
        let url = Origin.repository(Self.repository, images: Self.images, tag: "v2.42.0")
            .imageURL(path: "bestiary/tokens/MF/Goblin.webp")
        #expect(url?
            .absoluteString ==
            "https://raw.githubusercontent.com/octocat/Hello-Images/v2.42.0/bestiary/tokens/MF/Goblin.webp")
    }

    @Test
    func `imageURL(path:) of a site is under its images`() throws {
        let siteURL = try #require(URL(string: "http://127.0.0.1:5050"))
        let url = Origin.site(siteURL).imageURL(path: "bestiary/tokens/MF/Goblin.webp")
        #expect(url?.absoluteString == "http://127.0.0.1:5050/img/bestiary/tokens/MF/Goblin.webp")
    }

    @Test(arguments: [
        Origin.folder(URL(filePath: "/Users/Shared/5etools")),
        Origin.homebrewFile(URL(filePath: "/Users/Shared/Tower of Arrears.json")),
        Origin.homebrewRepository(GitHubRepository(owner: "octocat", name: "Hello-World"), branch: "master"),
        Origin.repository(
            GitHubRepository(owner: "octocat", name: "Hello-World"),
            images: GitHubRepository(owner: "octocat", name: "Hello-Images"),
            tag: "v2.42.0",
        ),
        Origin.site(URL(filePath: "/5etools")),
        Origin.folder(URL(filePath: "/Users/Shared/5etools"), version: "2.42.0"),
        Origin.homebrewRepository(
            GitHubRepository(owner: "octocat", name: "Hello-World"),
            branch: "master",
            commit: "7fd1a60",
        ),
        Origin.repository(
            GitHubRepository(owner: "octocat", name: "Hello-World"),
            images: GitHubRepository(owner: "octocat", name: "Hello-Images"),
            tag: "v2.42.0",
            version: "2.42.0",
        ),
        Origin.site(URL(filePath: "/5etools"), version: "2.42.0"),
    ])
    func `decodes as it was encoded`(origin: Origin) throws {
        let data = try JSONEncoder().encode(origin)
        #expect(try JSONDecoder().decode(Origin.self, from: data) == origin)
    }
}
