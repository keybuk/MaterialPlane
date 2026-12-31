//
//  Source+Section.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/26.
//

import FifthEdition
import Foundation

extension Source {
    /// Sections that the sources of a catalog are shown in, in the order they are shown.
    enum Section: CaseIterable, Equatable, Hashable, Sendable {
        /// Core rulebooks.
        case coreRulebooks

        /// Books supplementing the core rules, with their alternate printings.
        case supplements

        /// Campaign settings, with their alternate printings.
        case settings

        /// Adventures of every group.
        case adventures

        /// Books of the remaining groups, such as screens and recipe books.
        case otherBooks

        /// Sources that are neither listed as a book nor as an adventure.
        case otherSources
    }

    /// Section that the source is shown in.
    var section: Section {
        switch kind {
        case .adventure: .adventures
        case .book(.core): .coreRulebooks
        case .book(.setting), .book(.settingAlt): .settings
        case .book(.supplement), .book(.supplementAlt): .supplements
        case .book: .otherBooks
        case .other: .otherSources
        }
    }
}

extension Source.Section {
    /// Returns the name of the section, as its heading.
    /// - Parameter locale: Locale of the text.
    /// - Returns: Name of the section.
    func name(locale: Locale = .current) -> String {
        switch self {
        case .adventures: String(localized: "Adventures", locale: locale)
        case .coreRulebooks: String(localized: "Core Rulebooks", locale: locale)
        case .otherBooks: String(localized: "Other Books", locale: locale)
        case .otherSources: String(localized: "Other Sources", locale: locale)
        case .settings: String(localized: "Settings", locale: locale)
        case .supplements: String(localized: "Supplements", locale: locale)
        }
    }
}

extension Catalog {
    /// Editions in the order their sources are shown: the newest rules first, and sources of no edition last.
    private static let editions: [Edition?] = [.modern, .legacy, nil]

    /// Returns the sources that are shown in a section.
    ///
    /// Sources of the 5.5e (2024) rules come before those of the 5e (2014) rules, and those of neither come last.
    /// The sources of each are in the order the catalog offers them.
    /// - Parameter section: Section of the catalog.
    /// - Returns: Sources of the section, which may be none.
    func sources(in section: Source.Section) -> [Source] {
        let sources = sources.filter { $0.section == section }
        return Self.editions.flatMap { edition in sources.filter { $0.edition == edition } }
    }
}
