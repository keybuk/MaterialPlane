//
//  GitHub+Downloading.swift
//  FifthEdition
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
    /// - Returns: Array of releases from the given API URL.
    static func releasesFrom(url: URL) async throws -> [GitHubRelease] {
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue(apiVersion, forHTTPHeaderField: "X-GitHub-Api-Version")

        let (data, response) = try await URLSession.shared.data(for: request)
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
    /// - Returns: Array of releases for the given repository.
    static func releasesFor(owner: String, name: String)
        async throws -> [GitHubRelease]
    {
        let url = Self.urlFor(owner: owner, name: name)
        return try await Self.releasesFrom(url: url)
    }
}
