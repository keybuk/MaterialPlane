//
//  ContentIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import FifthEdition
import Foundation
import SwiftData

@Model
final class ContentIndex {
    var name: String
    var createdAt: Date

    var sourceReleaseData: Data
    var imageReleaseData: Data

    /// Whether this content has bee imported.
    var isImported: Bool = false

    /// Whether this content should be imported.
    ///
    /// `true` indicates this content should be imported, `false` indicated it should not, and `nil` indicates that the
    /// decision has not yet been made.
    var shouldImport: Bool?

    @Relationship(deleteRule: .cascade)
    var bookIndexes = [BookIndex]()

    @Relationship(deleteRule: .cascade)
    var creatureIndexes = [CreatureIndex]()

    init?(sourceRelease: GitHubRelease, imageRelease: GitHubRelease) {
        guard let name = sourceRelease.name else {
            print("GitHubRelease is missing name")
            return nil
        }

        self.name = name
        createdAt = sourceRelease.createdAt

        do {
            sourceReleaseData = try JSONEncoder().encode(sourceRelease)
            imageReleaseData = try JSONEncoder().encode(imageRelease)
        } catch {
            print("GitHubRelease \(name) could not be encoded: \(error.localizedDescription)")
            return nil
        }
    }
}

extension ContentIndex {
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
