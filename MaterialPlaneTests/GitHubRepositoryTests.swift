//
//  GitHubRepositoryTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct GitHubRepositoryTests {
    @Test
    func `rawURL(reference:path:) is under the owner, name and reference`() {
        let repository = GitHubRepository(owner: "octocat", name: "Hello-World")
        let url = repository.rawURL(reference: "v1.0.0", path: "data/books.json")
        #expect(url.absoluteString == "https://raw.githubusercontent.com/octocat/Hello-World/v1.0.0/data/books.json")
    }

    @Test
    func `rawURL(reference:path:) encodes the characters of a path`() {
        let repository = GitHubRepository(owner: "octocat", name: "Hello-World")
        let url = repository.rawURL(reference: "master", path: "adventure/Leasehold Press; Tower of Arrears.json")
        #expect(url.path(percentEncoded: false)
            == "/octocat/Hello-World/master/adventure/Leasehold Press; Tower of Arrears.json")
        #expect(url.absoluteString.contains("Leasehold%20Press"))
    }
}
