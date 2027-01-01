//
//  Origin.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation

/// Place that 5etools or Homebrew content is read from.
///
/// An origin is what the user gives the app, an address or something on this Mac. It says where files are found, and
/// once they have been read, which version of the content they hold; what they offer is learned by reading them.
///
/// Two origins are equal when they are the same place at the same version. The same place at another version is an
/// update of it, and ``isSamePlace(as:)`` says that they are one catalog.
enum Origin: Codable, Equatable, Hashable, Sendable {
    /// Copy of 5etools in a folder on this Mac, with the version it holds.
    case folder(URL, version: String? = nil)

    /// Single Homebrew file, on this Mac or on the web, which has no version.
    case homebrewFile(URL)

    /// Homebrew repository on GitHub, read as it is on a branch, with the commit that the branch is at.
    case homebrewRepository(GitHubRepository, branch: String, commit: String? = nil)

    /// 5etools repository on GitHub, read as it was at a release, with the repository holding its images and the
    /// version that the release holds.
    case repository(GitHubRepository, images: GitHubRepository, tag: String, version: String? = nil)

    /// 5etools site at an address, such as one the user hosts, with the version it holds.
    case site(URL, version: String? = nil)
}

extension Origin {
    /// Version of the content of the origin, or `nil` until it has been read.
    ///
    /// 5etools has the version of its latest release, and a Homebrew repository the commit that its branch is at.
    /// A single Homebrew file has none.
    var version: String? {
        switch self {
        case let .folder(_, version), let .repository(_, _, _, version), let .site(_, version):
            version
        case .homebrewFile:
            nil
        case let .homebrewRepository(_, _, commit):
            commit
        }
    }

    /// Returns the origin with its content at a version.
    /// - Parameter version: Version that the files of the origin hold, or `nil` when it isn't known.
    /// - Returns: Origin of the same place at the version. A single Homebrew file is returned as it is.
    func with(version: String?) -> Origin {
        switch self {
        case let .folder(url, _):
            .folder(url, version: version)
        case .homebrewFile:
            self
        case let .homebrewRepository(repository, branch, _):
            .homebrewRepository(repository, branch: branch, commit: version)
        case let .repository(repository, images, tag, _):
            .repository(repository, images: images, tag: tag, version: version)
        case let .site(url, _):
            .site(url, version: version)
        }
    }

    /// Returns whether another origin is the same place, whichever version or release each is at.
    /// - Parameter other: Origin to compare with.
    /// - Returns: `true` when both are the one catalog, such as the same folder, or the same repositories.
    func isSamePlace(as other: Origin) -> Bool {
        switch (self, other) {
        case let (.folder(url, _), .folder(otherURL, _)),
             let (.homebrewFile(url), .homebrewFile(otherURL)),
             let (.site(url, _), .site(otherURL, _)):
            url == otherURL
        case let (.homebrewRepository(repository, branch, _), .homebrewRepository(otherRepository, otherBranch, _)):
            repository == otherRepository && branch == otherBranch
        case let (.repository(repository, images, _, _), .repository(otherRepository, otherImages, _, _)):
            repository == otherRepository && images == otherImages
        default:
            false
        }
    }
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
        case let .folder(url, _), let .site(url, _):
            url.appending(path: path, directoryHint: .notDirectory)
        case .homebrewFile:
            nil
        case let .homebrewRepository(repository, branch, _):
            repository.rawURL(reference: branch, path: path)
        case let .repository(repository, _, tag, _):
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
        case let .folder(url, _), let .site(url, _):
            url.appending(path: Self.imagesPath, directoryHint: .isDirectory)
                .appending(path: path, directoryHint: .notDirectory)
        case .homebrewFile, .homebrewRepository:
            nil
        case let .repository(_, images, tag, _):
            images.rawURL(reference: tag, path: path)
        }
    }
}
