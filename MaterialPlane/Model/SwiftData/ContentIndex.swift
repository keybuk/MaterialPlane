//
//  ContentIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import FifthEdition
import Foundation
import OSLog
import SwiftData

/// Release of 5etools content, and the creatures imported from it.
@Model
final class ContentIndex {
    /// Format of the creatures imported by this version of the app.
    ///
    /// Increase this when a FifthEdition update changes how creatures are encoded, so that those imported before
    /// can't be read.
    static let currentFormat = 1

    /// Name of the release.
    var name: String

    /// Date the source release was created.
    var createdAt: Date

    /// Source release, encoded as JSON.
    var sourceReleaseData: Data

    /// Image release, encoded as JSON.
    var imageReleaseData: Data

    /// Whether this content has been imported.
    var isImported: Bool = false

    /// Whether this content should be imported.
    ///
    /// `true` indicates this content should be imported, `false` indicated it should not, and `nil` indicates that the
    /// decision has not yet been made.
    var shouldImport: Bool?

    /// Format of the imported creatures.
    ///
    /// Content imported in an older format can't be read, and doesn't count as imported.
    var format: Int = 0

    /// Creatures imported from the release.
    @Relationship(deleteRule: .cascade)
    var creatureIndexes = [CreatureIndex]()

    /// Create an index for a release.
    /// - Parameters:
    ///   - sourceRelease: Release of the 5etools source.
    ///   - imageRelease: Release of the 5etools images.
    init?(sourceRelease: GitHubRelease, imageRelease: GitHubRelease) {
        guard let name = sourceRelease.name else {
            Logger.model.error("GitHubRelease is missing name")
            return nil
        }

        self.name = name
        createdAt = sourceRelease.createdAt
        format = Self.currentFormat

        do {
            sourceReleaseData = try JSONEncoder().encode(sourceRelease)
            imageReleaseData = try JSONEncoder().encode(imageRelease)
        } catch {
            Logger.model.error(
                "GitHubRelease \(name) could not be encoded: \(error.localizedDescription, privacy: .public)",
            )
            return nil
        }
    }
}

extension ContentIndex {
    /// Release of the 5etools source.
    @Transient
    var sourceRelease: GitHubRelease {
        get {
            do {
                return try JSONDecoder().decode(GitHubRelease.self, from: sourceReleaseData)
            } catch {
                preconditionFailure("sourceRelease \(name) could not be decoded from ContentIndex: \(error)")
            }
        }
        set {
            do {
                sourceReleaseData = try JSONEncoder().encode(newValue)
            } catch {
                preconditionFailure("sourceRelease \(name) could not be encoded into ContentIndex: \(error)")
            }
        }
    }

    /// Release of the 5etools images.
    @Transient
    var imageRelease: GitHubRelease {
        get {
            do {
                return try JSONDecoder().decode(GitHubRelease.self, from: imageReleaseData)
            } catch {
                preconditionFailure("imageRelease \(name) could not be decoded from ContentIndex: \(error)")
            }
        }
        set {
            do {
                imageReleaseData = try JSONEncoder().encode(newValue)
            } catch {
                preconditionFailure("imageRelease \(name) could not be encoded into ContentIndex: \(error)")
            }
        }
    }
}
