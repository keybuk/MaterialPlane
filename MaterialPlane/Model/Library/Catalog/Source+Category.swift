//
//  Source+Category.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import Foundation

extension Source {
    /// Categories that the sources of a catalog are filtered by, in the order they are offered.
    enum Category: String, CaseIterable, Equatable, Hashable, Sendable {
        /// Books of every group.
        case books

        /// Adventures of every group.
        case adventures

        /// Sources that are neither listed as a book nor as an adventure.
        case other
    }

    /// Category that the source is filtered by.
    var category: Category {
        switch kind {
        case .adventure: .adventures
        case .book: .books
        case .other: .other
        }
    }
}

extension Source.Category {
    /// Returns the name of the category, as the option that shows its sources.
    /// - Parameter locale: Locale of the text.
    /// - Returns: Name of the category.
    func name(locale: Locale = .current) -> String {
        switch self {
        case .adventures: String(localized: "Adventures", locale: locale)
        case .books: String(localized: "Books", locale: locale)
        case .other: String(localized: "Other", locale: locale)
        }
    }
}
