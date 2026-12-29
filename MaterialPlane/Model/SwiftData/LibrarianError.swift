//
//  LibrarianError.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import SwiftData

/// Errors thrown by ``Librarian``.
enum LibrarianError: Error {
    /// The index with this identifier is no longer in the store.
    case missing(PersistentIdentifier)
}
