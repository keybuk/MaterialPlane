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

    var isImported: Bool = false
    var shouldImport: Bool?

    @Relationship(deleteRule: .cascade)
    var creatureIndexes = [CreatureIndex]()

    init?(sourceRelease: GitHubRelease, imageRelease: GitHubRelease) {
        guard let name = sourceRelease.name else {
            preconditionFailure("GitHub Release is missing name")
        }

        self.name = name
        createdAt = sourceRelease.createdAt

        do {
            sourceReleaseData = try JSONEncoder().encode(sourceRelease)
            imageReleaseData = try JSONEncoder().encode(imageRelease)
        } catch {
            preconditionFailure("GitHub Release data \(name) could not be decoded: \(error.localizedDescription)")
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
                preconditionFailure("sourceRelease could not be decoded from ContentIndex: \(error)")
            }
        }
        set {
            do {
                sourceReleaseData = try JSONEncoder().encode(newValue)
            } catch {
                preconditionFailure("sourceRelease could not be encoded into ContentIndex: \(error)")
            }
        }
    }

    @Transient
    var imageRelease: GitHubRelease {
        get {
            do {
                return try JSONDecoder().decode(GitHubRelease.self, from: imageReleaseData)
            } catch {
                preconditionFailure("imageRelease could not be decoded from ContentIndex: \(error)")
            }
        }
        set {
            do {
                imageReleaseData = try JSONEncoder().encode(newValue)
            } catch {
                preconditionFailure("imageRelease could not be encoded into ContentIndex: \(error)")
            }
        }
    }
}
