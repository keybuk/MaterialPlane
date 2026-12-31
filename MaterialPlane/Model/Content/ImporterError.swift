//
//  ImporterError.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation

/// Errors thrown by ``Importer``.
enum ImporterError: Equatable, Error {
    /// The catalog doesn't list the source with this identifier.
    case unlisted(String)
}

extension ImporterError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case let .unlisted(identifier): String(localized: "The catalog doesn't offer the source \(identifier).")
        }
    }
}
