//
//  GitHubRelease.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/25.
//

import Foundation

/// Release published on GitHub.
struct GitHubRelease: Codable, Equatable {
    /// Version of the GitHub REST API that these types decode.
    static let apiVersion = "2022-11-28"

    /// API URL of the release.
    var url: URL

    /// URL of the release on GitHub.
    var htmlURL: URL

    /// API URL of the release's assets.
    var assetsURL: URL

    /// URL template for uploading assets to the release.
    var uploadURL: URL

    /// URL of the source code as a tarball.
    var tarballURL: URL?

    /// URL of the source code as a ZIP archive.
    var zipballURL: URL?

    /// Unique identifier of the release.
    var id: Int

    /// GraphQL node identifier of the release.
    var nodeID: String

    /// Name of the tag.
    var tagName: String

    /// Commitish value that determines where the Git tag is created from.
    var targetCommitish: String

    /// Name of the release.
    var name: String?

    /// Text describing the contents of the release, in Markdown.
    var body: String?

    /// Whether the release is a draft (unpublished) release.
    var isDraft: Bool

    /// Whether the release is identified as a prerelease, rather than a full release.
    var isPrerelease: Bool

    /// Whether the release is immutable.
    var isImmutable: Bool?

    /// Date the release was created.
    var createdAt: Date

    /// Date the release was published.
    var publishedAt: Date?

    /// Date the release was last updated.
    var updatedAt: Date?

    /// User who created the release.
    var author: GitHubSimpleUser

    /// Files attached to the release.
    var assets: [GitHubAsset]

    /// Text describing the contents of the release, rendered as HTML.
    var bodyHTML: String?

    /// Text describing the contents of the release, as plain text.
    var bodyText: String?

    /// Number of users mentioned in the release notes.
    var mentionsCount: Int?

    /// URL of the release discussion.
    var discussionURL: URL?

    /// Reactions to the release.
    var reactions: GitHubReaction?
}

/// Data related to a release.
///
/// Usually a downloadable asset.
struct GitHubAsset: Codable, Equatable {
    /// API URL of the asset.
    var url: URL

    /// URL to download the asset from in a browser.
    var browserDownloadURL: URL

    /// Unique identifier of the asset.
    var id: Int

    /// GraphQL node identifier of the asset.
    var nodeID: String

    /// File name of the asset.
    var name: String

    /// Label shown in place of the file name.
    var label: String?

    /// State of the asset.
    var state: State

    /// Media type of the asset.
    var contentType: String

    /// Size of the asset in bytes.
    var size: Int

    /// Digest of the asset's contents, such as `sha256:…`.
    var digest: String?

    /// Number of times the asset has been downloaded.
    var downloadCount: Int

    /// Date the asset was uploaded.
    var createdAt: Date

    /// Date the asset was last updated.
    var updatedAt: Date

    /// User who uploaded the asset.
    var uploader: GitHubSimpleUser?
}

extension GitHubAsset {
    /// State of a release asset.
    enum State: String, Codable, Equatable {
        /// Asset whose upload hasn't finished.
        case open

        /// Asset that has been uploaded.
        case uploaded
    }
}

/// User on GitHub.
struct GitHubSimpleUser: Codable, Equatable {
    /// Display name of the user.
    var name: String?

    /// Public email address of the user.
    var email: String?

    /// Username of the user.
    var login: String

    /// Unique identifier of the user.
    var id: Int

    /// GraphQL node identifier of the user.
    var nodeID: String

    /// URL of the user's avatar image.
    var avatarURL: URL

    /// Gravatar identifier of the user, now always empty.
    var gravatarID: String?

    /// API URL of the user.
    var url: URL

    /// URL of the user's profile on GitHub.
    var htmlURL: URL

    /// API URL of the user's followers.
    var followersURL: URL

    /// API URL template of the users this user follows.
    var followingURL: URL

    /// API URL template of the user's gists.
    var gistsURL: URL

    /// API URL template of the repositories the user has starred.
    var starredURL: URL

    /// API URL of the repositories the user watches.
    var subscriptionsURL: URL

    /// API URL of the user's organizations.
    var organizationsURL: URL

    /// API URL of the user's repositories.
    var reposURL: URL

    /// API URL template of the user's events.
    var eventsURL: URL

    /// API URL of the events the user has received.
    var receivedEventsURL: URL

    /// Type of account, such as `User`, `Organization` or `Bot`.
    var type: String

    /// Whether the user is a GitHub site administrator.
    var siteAdmin: Bool

    /// Date the user starred a repository, when listing stargazers.
    var starredAt: String?

    /// Whether the user's profile is shown as `public` or `private`.
    var userViewType: String?
}

/// Reactions to the release.
struct GitHubReaction: Codable, Equatable {
    /// API URL of the reactions.
    var url: URL

    /// Total number of reactions.
    var totalCount: Int

    /// Number of 👍 reactions.
    var plusOne: Int

    /// Number of 👎 reactions.
    var minusOne: Int

    /// Number of 😄 reactions.
    var laugh: Int

    /// Number of 😕 reactions.
    var confused: Int

    /// Number of ❤️ reactions.
    var heart: Int

    /// Number of 🎉 reactions.
    var hooray: Int

    /// Number of 👀 reactions.
    var eyes: Int

    /// Number of 🚀 reactions.
    var rocket: Int
}
