//
//  ContentLoaderError.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation

/// Error loading a file of content.
struct ContentLoaderError: Error, Sendable {
    /// Path of the file from the root of the origin, such as `data/tables.json`.
    var path: String

    /// Error fetching, reading or decoding the file.
    var underlyingError: any Error
}

extension ContentLoaderError: LocalizedError {
    var errorDescription: String? {
        String(localized: "\(path) couldn't be read. \(underlyingError.localizedDescription)")
    }
}
