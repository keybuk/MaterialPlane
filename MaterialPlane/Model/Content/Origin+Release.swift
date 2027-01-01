//
//  Origin+Release.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation

extension Origin {
    /// Create the origin of a 5etools repository at its latest release.
    /// - Parameters:
    ///   - repository: Repository holding the data.
    ///   - images: Repository holding the images.
    ///   - releases: Releases of `repository`.
    ///   - imageReleases: Releases of `images`.
    ///
    /// Fails if `repository` has no published release that `images` has also published under the same tag, since the
    /// data of one release names images that another may not have.
    init?(
        repository: GitHubRepository,
        images: GitHubRepository,
        releases: [GitHubRelease],
        imageReleases: [GitHubRelease],
    ) {
        let imageTagNames = Set(
            imageReleases
                .filter { release in !release.isDraft && !release.isPrerelease }
                .map(\.tagName),
        )
        let release = releases
            .filter { release in imageTagNames.contains(release.tagName) }
            .latest
        guard let release else {
            return nil
        }

        self = .repository(repository, images: images, tag: release.tagName)
    }

    /// Returns the origin at the latest release, when that isn't the release it is at now, by listing the releases
    /// of its repositories.
    /// - Parameter urlSession: `URLSession` to list the releases with.
    /// - Returns: Origin of the same repositories at their latest release, whose version isn't known until it is
    ///   read, or `nil` if the origin is already at it, has no release to move to, or isn't a repository at a release.
    /// - Throws: An error when the releases can't be listed.
    func updated(urlSession: URLSession = .shared) async throws -> Origin? {
        guard case let .repository(repository, images, _, _) = self else { return nil }

        let releases = try await GitHubRelease.releasesFor(
            owner: repository.owner,
            name: repository.name,
            urlSession: urlSession,
        )
        let imageReleases = try await GitHubRelease.releasesFor(
            owner: images.owner,
            name: images.name,
            urlSession: urlSession,
        )
        return updated(releases: releases, imageReleases: imageReleases)
    }

    /// Returns the origin at the latest release, when that isn't the release it is at now.
    /// - Parameters:
    ///   - releases: Releases of the repository holding the data.
    ///   - imageReleases: Releases of the repository holding the images.
    /// - Returns: Origin of the same repositories at their latest release, whose version isn't known until it is
    ///   read, or `nil` if the origin is already at it, has no release to move to, or isn't a repository at a release.
    func updated(releases: [GitHubRelease], imageReleases: [GitHubRelease]) -> Origin? {
        if case let .repository(repository, images, tag, _) = self,
           let latest = Origin(
               repository: repository,
               images: images,
               releases: releases,
               imageReleases: imageReleases,
           ),
           case let .repository(_, _, latestTag, _) = latest,
           latestTag != tag
        {
            latest
        } else {
            nil
        }
    }
}
