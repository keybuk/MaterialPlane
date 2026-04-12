//
//  Book+Cover.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 4/8/26.
//

import FifthEdition
import Foundation

extension Book {
    /// Path of cover image for this book.
    nonisolated var coverPath: String? {
        if case let .path(coverPath) = cover {
            coverPath
        } else {
            nil
        }
    }

    /// URL of cover image for this book.
    nonisolated var coverURL: URL? {
        if let coverPath {
            URL.applicationSupportDirectory.appending(path: coverPath)
        } else {
            nil
        }
    }
}
