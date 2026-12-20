//
//  GitHubRelease+Releases.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/25.
//

import Foundation

extension GitHubRelease {
    /// Construct URL for GitHub releases API.
    /// - Parameters:
    ///   - owner: Repository owner.
    ///   - name: Repository name.
    /// - Returns: GitHub releases API URL for the given parameters..
    static func urlFor(owner: String, name: String) -> URL {
        URL(string: "https://api.github.com/repos/\(owner)/\(name)/releases")!
    }

    /// Fetch releases from GitHub API.
    /// - Parameters:
    ///   - url: GitHub releases API URL.
    ///   - urlSession: `URLSession` to use for the fetch, defaults to `.shared.`
    /// - Returns: Array of releases from the given API URL.
    static func releasesFrom(url: URL, session urlSession: URLSession = .shared) async throws -> [GitHubRelease] {
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue(apiVersion, forHTTPHeaderField: "X-GitHub-Api-Version")

        let (data, response) = try await urlSession.data(for: request)
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            return []
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        return try decoder.decode([GitHubRelease].self, from: data)
    }

    /// Fetch releases from GitHub API.
    /// - Parameters:
    ///   - owner: Repository owner.
    ///   - name: Repository name.
    ///   - urlSession: `URLSession` to use for the fetch, defaults to `.shared.`
    /// - Returns: Array of releases for the given repository.
    static func releasesFor(owner: String, name: String, urlSession: URLSession = .shared)
        async throws -> [GitHubRelease]
    {
        let url = Self.urlFor(owner: owner, name: name)
        return try await Self.releasesFrom(url: url, session: urlSession)
    }
}

extension Collection<GitHubRelease> {
    /// Latest release.
    ///
    /// Returns the most recently created release that is neither a draft nor pre-release.
    var latest: Element? {
        filter { release in
            !release.isDraft && !release.isPrerelease
        }
        .sorted { lhs, rhs in
            lhs.createdAt > rhs.createdAt
        }
        .first
    }

    /// Published release with the given name.
    /// - Parameter name: Name of the release.
    /// - Returns: The release, or `nil` if there is no published release with that name.
    subscript(name name: String) -> Element? {
        first { release in
            release.name == name && !release.isDraft && !release.isPrerelease
        }
    }
}
