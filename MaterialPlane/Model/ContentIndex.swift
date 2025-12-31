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

    var sourceRelease: GitHubRelease
    var imageRelease: GitHubRelease

    var isImported: Bool = false
    var shouldImport: Bool? = nil

    @Relationship(deleteRule: .cascade)
    var creatureIndexes = [CreatureIndex]()

    init?(sourceRelease: GitHubRelease, imageRelease: GitHubRelease) {
        guard let name = sourceRelease.name else { return nil }

        self.name = name
        self.createdAt = sourceRelease.createdAt

        self.sourceRelease = sourceRelease
        self.imageRelease = imageRelease
    }
}
