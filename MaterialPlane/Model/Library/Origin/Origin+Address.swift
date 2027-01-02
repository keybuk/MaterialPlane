//
//  Origin+Address.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation

extension Origin {
    /// Host of the addresses of repositories on GitHub.
    private static let gitHubHost = "github.com"

    /// Ending of the address that a repository is cloned from, which isn't part of its name.
    private static let gitSuffix = ".git"

    /// Ending of the name of the repository of images that goes with a repository of sources.
    private static let imagesSuffix = "-img"

    /// Create the origin that an address names.
    ///
    /// The address of a repository on GitHub, such as `https://github.com/5etools-mirror-3/5etools-src` or the
    /// address it is cloned from, is that repository at its latest release, with its images in the repository beside
    /// it whose name ends `-img`. Any other address on the web is a 5etools site, and the path of a folder on this Mac
    /// is a folder of 5etools.
    /// - Parameters:
    ///   - address: Address typed by the user.
    ///   - urlSession: `URLSession` to list the releases of a repository with.
    /// - Throws: ``AddressError`` when the address names nothing that can be read, or an error when the releases of
    ///   a repository can't be listed.
    init(address: String, urlSession: URLSession = .shared) async throws {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if address.hasPrefix("/") {
            self = .folder(URL(filePath: address, directoryHint: .isDirectory))
            return
        }

        guard let url = URL(string: address), let scheme = url.scheme, ["http", "https"].contains(scheme),
              let host = url.host()
        else {
            throw AddressError.invalid
        }

        guard host == Self.gitHubHost else {
            self = .site(url)
            return
        }

        // An address on GitHub names a repository by its owner and its name, whatever follows them.
        let components = url.pathComponents.filter { $0 != "/" }
        guard components.count >= 2 else {
            throw AddressError.invalid
        }

        let repositoryName = if components[1].hasSuffix(Self.gitSuffix) {
            String(components[1].dropLast(Self.gitSuffix.count))
        } else {
            components[1]
        }
        let repository = GitHubRepository(owner: components[0], name: repositoryName)
        let name = if repository.name.hasSuffix(Self.sourceSuffix) {
            String(repository.name.dropLast(Self.sourceSuffix.count))
        } else {
            repository.name
        }
        let images = GitHubRepository(owner: repository.owner, name: name + Self.imagesSuffix)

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
        guard let origin = Origin(
            repository: repository,
            images: images,
            releases: releases,
            imageReleases: imageReleases,
        ) else {
            throw AddressError.noRelease
        }

        self = origin
    }
}

extension Origin {
    /// Address of the origin as it is shown, without its scheme.
    ///
    /// A folder or file on this Mac is shown by its path, a repository as it is addressed on GitHub, and anything
    /// else on the web by its host and path.
    var displayString: String {
        switch self {
        case let .folder(url, _), let .homebrewFile(url), let .site(url, _):
            url.displayString
        case let .homebrewRepository(repository, _, _), let .repository(repository, _, _, _):
            "\(Self.gitHubHost)/\(repository.owner)/\(repository.name)"
        }
    }
}

extension Origin {
    /// Error making an origin from an address.
    enum AddressError: Equatable, Error {
        /// The address isn't a path or one on the web, or names no repository on GitHub.
        case invalid

        /// The repository has no release whose images have been released too.
        case noRelease
    }
}

extension Origin.AddressError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalid:
            String(localized: "This isn't the address of a 5etools site or GitHub repository, or the path of a folder.")
        case .noRelease:
            String(localized: "This repository has no release with a release of its images to match.")
        }
    }
}

private extension URL {
    /// Address of the URL as it is shown: the path of a file, or an address on the web without its scheme, and
    /// neither with a slash at its end.
    var displayString: String {
        let address = if !isFileURL, let scheme {
            String(absoluteString.dropFirst(scheme.count + "://".count))
        } else {
            path(percentEncoded: false)
        }

        return if address.count > 1, address.hasSuffix("/") { String(address.dropLast()) } else { address }
    }
}
