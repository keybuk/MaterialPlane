//
//  GitHub.swift
//  FifthEdition
//
//  Created by Scott James Remnant on 12/24/25.
//

import Foundation

/// Release published on GitHub.
nonisolated struct GitHubRelease: Codable, Equatable {
    static let apiVersion = "2022-11-28"

    var url: URL
    var htmlURL: URL
    var assetsURL: URL
    var uploadURL: URL
    var tarballURL: URL?
    var zipballURL: URL?

    var id: Int
    var nodeID: String
    var tagName: String
    var targetCommitish: String
    var name: String?
    var body: String?

    var isDraft: Bool
    var isPrerelease: Bool
    var isImmutable: Bool?

    var createdAt: Date
    var publishedAt: Date?
    var updatedAt: Date?

    var author: GitHubSimpleUser
    var assets: [GitHubAsset]

    var bodyHTML: String?
    var bodyText: String?

    var mentionsCount: Int?
    var discussionURL: URL?
    var reactions: GitHubReaction?
}

/// Data releases to a release.
///
/// Usually a downloadable asset.
nonisolated struct GitHubAsset: Codable, Equatable {
    enum State: String, Codable, Equatable {
        case open
        case uploaded
    }

    var url: URL
    var browserDownloadURL: URL

    var id: Int
    var nodeID: String
    var name: String
    var label: String?

    var state: State

    var contentType: String
    var size: Int
    var digest: String?
    var downloadCount: Int
    var createdAt: Date
    var updatedAt: Date

    var uploader: GitHubSimpleUser?
}

/// User on GitHub.
nonisolated struct GitHubSimpleUser: Codable, Equatable {
    var name: String?
    var email: String?
    var login: String
    var id: Int
    var nodeID: String

    var avatarURL: URL
    var gravatarID: String?

    var url: URL
    var htmlURL: URL
    var followersURL: URL
    var followingURL: URL
    var gistsURL: URL
    var starredURL: URL
    var subscriptionsURL: URL
    var organizationsURL: URL
    var reposURL: URL
    var eventsURL: URL
    var receivedEventsURL: URL

    var type: String
    var siteAdmin: Bool
    var starredAt: String?
    var userViewType: String?
}

/// Reactions to the release.
nonisolated struct GitHubReaction: Codable, Equatable {
    var url: URL

    var totalCount: Int
    var plusOne: Int
    var minusOne: Int

    var laugh: Int
    var confused: Int
    var heart: Int
    var hooray: Int
    var eyes: Int
    var rocket: Int
}
