//
//  ContentIndex+GitHub.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import FifthEdition
import SwiftData

extension ContentIndex {
    static let repositoryOwner = "5etools-mirror-3"
    static let sourceRepository = "5etools-src"
    static let imagesRepository = "5etools-img"

    static func latestFromGitHub(in context: ModelContext) async throws -> ContentIndex? {
        // Check for the latest release, and that it has a matching images release.
        guard let sourceRelease = try await GitHubRelease.releasesFor(owner: repositoryOwner, name: sourceRepository)
            .first,
            let releaseName = sourceRelease.name,
            let imageRelease = try await GitHubRelease
            .releasesFor(owner: repositoryOwner, name: imagesRepository)[name: releaseName]
        else {
            return nil
        }

        // Check to see if we've already downloaded it.
        if let contentIndex = try context.fetch(ContentIndex.fetchDescriptor(for: releaseName)).first {
            return contentIndex
        }

        if let contentIndex = ContentIndex(sourceRelease: sourceRelease, imageRelease: imageRelease) {
            context.insert(contentIndex)
            return contentIndex
        } else {
            return nil
        }
    }
}
