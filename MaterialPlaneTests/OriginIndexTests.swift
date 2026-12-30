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
}
