//
//  ImporterError.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

/// Errors thrown by ``Importer``.
enum ImporterError: Equatable, Error {
    /// The catalog doesn't list the source with this identifier.
    case unlisted(String)
}
