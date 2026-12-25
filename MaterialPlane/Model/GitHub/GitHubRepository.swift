//
//  GitHubRepository.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation

/// Repository on GitHub.
struct GitHubRepository: Codable, Equatable, Hashable, Sendable {
    /// Account that owns the repository.
    var owner: String

    /// Name of the repository.
    var name: String
}

extension GitHubRepository {
    /// URL that GitHub serves the files of every repository from, as they are stored.
    private static let rawBaseURL = URL(string: "https://raw.githubusercontent.com")!

    /// Returns the URL of a file in the repository, served as it is stored.
    /// - Parameters:
    ///   - reference: Branch, tag or commit to read the file at.
    ///   - path: Path of the file within the repository.
    /// - Returns: URL of the file.
    func rawURL(reference: String, path: String) -> URL {
        Self.rawBaseURL
            .appending(components: owner, name, reference, directoryHint: .isDirectory)
            .appending(path: path, directoryHint: .notDirectory)
    }
}
