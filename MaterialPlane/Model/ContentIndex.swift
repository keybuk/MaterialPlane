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

    @Transient
    var sourceRelease: GitHubRelease {
        get {
            do {
                return try JSONDecoder().decode(GitHubRelease.self, from: sourceReleaseData)
            } catch let error {
                fatalError("sourceRelease could not be decoded from ContentIndex: \(error)")
            }
        }
        set {
            do {
                sourceReleaseData = try JSONEncoder().encode(newValue)
            } catch let error {
                fatalError("sourceRelease could not be encoded into ContentIndex: \(error)")
            }
        }
    }

    @Transient
    var imageRelease: GitHubRelease {
        get {
            do {
                return try JSONDecoder().decode(GitHubRelease.self, from: imageReleaseData)
            } catch let error {
                fatalError("imageRelease could not be decoded from ContentIndex: \(error)")
            }
        }
        set {
            do {
                imageReleaseData = try JSONEncoder().encode(newValue)
            } catch let error {
                fatalError("imageRelease could not be encoded into ContentIndex: \(error)")
            }
        }
    }

    var isImported: Bool = false
    var shouldImport: Bool? = nil

    @Relationship(deleteRule: .cascade)
    var creatureIndexes = [CreatureIndex]()

    init?(sourceRelease: GitHubRelease, imageRelease: GitHubRelease) {
        guard let name = sourceRelease.name,
              let sourceReleaseData = try? JSONEncoder().encode(sourceRelease),
              let imageReleaseData = try? JSONEncoder().encode(imageRelease)
        else { return nil }

        self.name = name
        self.createdAt = sourceRelease.createdAt

        self.sourceReleaseData = sourceReleaseData
        self.imageReleaseData = imageReleaseData
    }
}
