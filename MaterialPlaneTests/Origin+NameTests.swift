//
//  Origin+NameTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct OriginNameTests {
    @Test(arguments: [
        (Origin.folder(URL(filePath: "/Users/Shared/Dungeons")), "Dungeons"),
        (Origin.homebrewFile(URL(filePath: "/Users/Shared/Tower of Arrears.json")), "Tower of Arrears.json"),
        (
            Origin.homebrewRepository(GitHubRepository(owner: "TheGiddyLimit", name: "homebrew"), branch: "master"),
            "homebrew",
        ),
        (
            Origin.repository(
                GitHubRepository(owner: "octocat", name: "Hello-World"),
                images: GitHubRepository(owner: "5etools-mirror-3", name: "5etools-img"),
                tag: "v1",
            ),
            "Hello-World",
        ),
    ])
    func `name is that of the folder, file or repository`(origin: Origin, name: String) {
        #expect(origin.name == name)
    }

    @Test
    func `name of a site is its host`() throws {
        let url = try #require(URL(string: "http://127.0.0.1:5050/"))
        #expect(Origin.site(url).name == "127.0.0.1")
    }

    @Test(arguments: [
        Origin.homebrewRepository(GitHubRepository(owner: "octocat", name: "5etools-src"), branch: "main"),
        Origin.repository(
            GitHubRepository(owner: "5etools-mirror-3", name: "5etools-src"),
            images: GitHubRepository(owner: "5etools-mirror-3", name: "5etools-img"),
            tag: "v2.42.0",
        ),
    ])
    func `name of a repository of sources leaves that ending out`(origin: Origin) {
        #expect(origin.name == "5etools")
    }

    @Test
    func `name of a folder of sources keeps that ending`() {
        #expect(Origin.folder(URL(filePath: "/Users/Shared/5etools-src")).name == "5etools-src")
    }

    @Test
    func `name of a repository that is only the ending is kept`() {
        let origin = Origin.homebrewRepository(GitHubRepository(owner: "octocat", name: "-src"), branch: "main")
        #expect(origin.name == "-src")
    }
}
