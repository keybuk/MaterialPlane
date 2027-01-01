//
//  OriginIndexTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import Testing
@testable import MaterialPlane

struct OriginIndexTests {
    @Test
    func `origin is the origin it was created for`() throws {
        let origin = Origin.repository(
            GitHubRepository(owner: "octocat", name: "Hello-World"),
            images: GitHubRepository(owner: "octocat", name: "Hello-Images"),
            tag: "v2.42.0",
        )

        let originIndex = try OriginIndex(origin)
        #expect(try originIndex.origin == origin)
        #expect(originIndex.name == "Hello-World")
        #expect(originIndex.sourceIndexes.isEmpty)
    }

    @Test
    func `update is the origin the catalog can be updated to, with its version`() throws {
        let repository = GitHubRepository(owner: "octocat", name: "Hello-World")
        let images = GitHubRepository(owner: "octocat", name: "Hello-Images")
        let update = Origin.repository(repository, images: images, tag: "v2.43.0", version: "2.43.0")

        let originIndex = try OriginIndex(.repository(repository, images: images, tag: "v2.42.0", version: "2.42.0"))
        #expect(try originIndex.update == nil)
        #expect(originIndex.version == "2.42.0")
        #expect(originIndex.updateVersion == nil)

        originIndex.updateData = try JSONEncoder().encode(update)
        #expect(try originIndex.update == update)
        #expect(originIndex.version == "2.42.0")
        #expect(originIndex.updateVersion == "2.43.0")
    }
}
