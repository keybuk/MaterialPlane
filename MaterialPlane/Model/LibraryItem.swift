//
//  LibraryItem.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import Foundation

/// Book or adventure in the library.
struct LibraryItem: Hashable, Identifiable {
    /// Unique identifier of the item.
    let id: String

    /// Whether the item is a book or an adventure.
    let kind: Kind

    /// Name of the book or adventure.
    let name: String
}

extension LibraryItem {
    /// Kind of library item.
    enum Kind: CaseIterable {
        /// Adventure.
        case adventure

        /// Book.
        case book
    }
}

extension LibraryItem {
    /// Placeholder items for the imported content, until books and adventures are parsed.
    // TODO: Replace with the books and adventures of the imported content.
    static let placeholders = [
        LibraryItem(id: "Content", kind: .book, name: "Content"),
    ]
}
