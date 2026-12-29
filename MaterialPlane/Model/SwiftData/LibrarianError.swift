//
//  LibrarianError.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData

/// Errors thrown by ``Librarian``.
enum LibrarianError: Error {
    /// The index with this identifier is no longer in the store.
    case missing(PersistentIdentifier)

    /// Content of this kind can't be stored or read, because it can't be encoded or decoded, or has no edition.
    case unsupported(Entity)
}
