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
    ///   - urlSession: `URLSession` to use, defaults to `.shared`.
    /// - Returns: Array of releases from the given API URL.
    static func releasesFrom(url: URL, session urlSession: URLSession = .shared) async throws -> [GitHubRelease] {
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue(apiVersion, forHTTPHeaderField: "X-GitHub-Api-Version")

        let (data, response) = try await urlSession.data(for: request)
        if let httpResponse = response as? HTTPURLResponse,
           httpResponse.statusCode != 200
        {
            throw URLError(.badServerResponse)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        return try decoder.decode([GitHubRelease].self, from: data)
    }

    /// Fetch releases from GitHub API.
    /// - Parameters:
    ///   - owner: Repository owner.
    ///   - name: Repository name.
    ///   - urlSession: `URLSession` to use, defaults to `.shared`.
    /// - Returns: Array of releases for the given repository.
    static func releasesFor(owner: String, name: String,
                            urlSession: URLSession = .shared)
        async throws -> [GitHubRelease]
    {
        let url = Self.urlFor(owner: owner, name: name)
        return try await Self.releasesFrom(url: url, session: urlSession)
    }
}
