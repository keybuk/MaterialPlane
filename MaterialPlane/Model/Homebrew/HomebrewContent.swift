//
//  HomebrewContent.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/6/26.
//

import FifthEdition
import Foundation

struct HomebrewContent {
    static let repoUrlBase = URL(string: "https://raw.githubusercontent.com/TheGiddyLimit/homebrew/master/")!

    /// Path of homebrew within repository.
    var path: String

    /// Full name of the homebrew.
    var name: String

    /// Abbreviated form of the name.
    var abbreviation: String

    /// Author of the homebrew.
    var author: String

    /// Status of the homebrew.
    var status: Homebrew.Meta.Status = .ready

    /// Rules edition this homebrew is compatible with.
    var edition: Edition = .modern

    /// Whether this is a partnered source.
    ///
    /// Usually shown under the "Partnered" section of "https://www.dndbeyond.com/sources".
    var isPartnered: Bool = false

    /// Date of publication.
    var published: Date?

    /// When the homebrew was added to the repository.
    ///
    /// Not guaranteed to be anywhere near accurate.
    var added: Date?

    /// When the homebrew was last modified.
    ///
    /// Not guaranteed to be anywhere near accurate.
    var lastModified = Date()

    /// Types of entity in the homebrew.
    var entities: Set<FifthEdition.Entity> = []

    /// Adventures and Books in the homebrew.
    var adventureBooks: Set<AdventureBook> = []
}

extension HomebrewContent {
    /// URL where the Homebrew resides.
    var url: URL {
        Self.repoUrlBase.appendingPathComponent(path)
    }
}

extension HomebrewContent: Identifiable {
    var id: String {
        path
    }
}

extension HomebrewContent {
    struct AdventureBook: Codable, Equatable, Hashable {
        /// Unique identifier.
        var id: String

        /// Source identifier.
        var source: String

        /// Adventure/book name..
        var name: String
    }
}

extension HomebrewContent {
    struct Meta: Equatable {
        /// Full name of the sources in the homebrew.
        var name: [String]

        /// Abbreviated form of the source names in the homebrew.
        var abbreviation: [String]

        /// Status of the homebrew.
        var status: Homebrew.Meta.Status?

        /// Rules edition this homebrew is compatible with.
        var edition: Edition

        /// Whether this is a partnered source.
        ///
        /// Usually shown under the "Partnered" section of "https://www.dndbeyond.com/sources".
        var isPartnered: Bool
    }
}

extension HomebrewContent {
    struct Timestamp: Equatable {
        /// When the homebrew was added to the repository.
        ///
        /// Not guaranteed to be anywhere near accurate.
        var added: Date?

        /// When the homebrew was last modified.
        ///
        /// Not guaranteed to be anywhere near accurate.
        var lastModified: Date

        /// Date of publication.
        var published: Date?
    }
}
