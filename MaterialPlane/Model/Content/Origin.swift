//
//  Origin.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation

/// Place that 5etools or Homebrew content is read from.
///
/// An origin is what the user gives the app, an address or something on this Mac. It only says where files are found;
/// what they offer is learned by reading them.
enum Origin: Codable, Equatable, Hashable, Sendable {
    /// Copy of 5etools in a folder on this Mac.
    case folder(URL)

    /// Single Homebrew file, on this Mac or on the web.
    case homebrewFile(URL)

    /// Homebrew repository on GitHub, read as it is on a branch.
    case homebrewRepository(GitHubRepository, branch: String)

    /// 5etools repository on GitHub, read as it was at a release, with the repository holding its images.
    case repository(GitHubRepository, images: GitHubRepository, tag: String)

    /// 5etools site at an address, such as one the user hosts.
    case site(URL)
}

extension Origin {
    /// Whether the files of the origin can never change, so that one already fetched needn't be asked about again.
    ///
    /// Only a repository read at a release is known not to change.
    var isImmutable: Bool {
        if case .repository = self { true } else { false }
    }

    /// Returns the URL of a data file.
    /// - Parameter path: Path of the file from the root of the origin, such as `data/books.json`.
    /// - Returns: URL of the file, or `nil` for a single Homebrew file, which has no other files.
    func dataURL(path: String) -> URL? {
        switch self {
        case let .folder(url), let .site(url):
            url.appending(path: path, directoryHint: .notDirectory)
        case .homebrewFile:
            nil
        case let .homebrewRepository(repository, branch):
            repository.rawURL(reference: branch, path: path)
        case let .repository(repository, _, tag):
            repository.rawURL(reference: tag, path: path)
        }
    }

    /// Path of the images in a folder or site, which keep them beside the data.
    private static let imagesPath = "img"

    /// Returns the URL of an image.
    /// - Parameter path: Path of the image from the root of the images, such as `bestiary/tokens/MM/Goblin.webp`.
    /// - Returns: URL of the image, or `nil` for Homebrew, which gives the whole address of each of its images.
    func imageURL(path: String) -> URL? {
        switch self {
        case let .folder(url), let .site(url):
            url.appending(path: Self.imagesPath, directoryHint: .isDirectory)
                .appending(path: path, directoryHint: .notDirectory)
        case .homebrewFile, .homebrewRepository:
            nil
        case let .repository(_, images, tag):
            images.rawURL(reference: tag, path: path)
        }
    }
}
