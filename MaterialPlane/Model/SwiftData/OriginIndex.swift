//
//  OriginIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import SwiftData

/// Origin whose catalog the user has added, and the sources imported from it.
@Model
final class OriginIndex {
    /// Origin, encoded as JSON.
    var originData: Data

    /// Name that the catalog of the origin is listed under.
    var name: String = ""

    /// Bookmark that keeps access to the folder or file of the origin, for one on this Mac.
    var bookmarkData: Data?

    /// Date the origin was last checked for changes.
    var checkedAt: Date?

    /// Origin that the catalog can be updated to, encoded as JSON: the same place at a newer version.
    var updateData: Data?

    /// Sources imported from the origin, and those being imported.
    @Relationship(deleteRule: .cascade)
    var sourceIndexes = [SourceIndex]()

    /// Create an index for an origin.
    /// - Parameter origin: Origin to index.
    /// - Throws: `EncodingError` when the origin can't be encoded.
    init(_ origin: Origin) throws {
        originData = try JSONEncoder().encode(origin)
        name = origin.name
    }
}

extension OriginIndex {
    /// Origin that is indexed.
    ///
    /// The origin of a folder or file on this Mac is as it was indexed, which the app may not have access to in this
    /// run; read it through ``accessibleOrigin``.
    /// - Throws: `DecodingError` when the origin can't be decoded.
    @Transient
    var origin: Origin {
        get throws {
            try JSONDecoder().decode(Origin.self, from: originData)
        }
    }

    /// Origin that the catalog can be updated to, the same place at a newer version, or `nil` when the last check
    /// found none.
    /// - Throws: `DecodingError` when the origin can't be decoded.
    @Transient
    var update: Origin? {
        get throws {
            if let updateData { try JSONDecoder().decode(Origin.self, from: updateData) } else { nil }
        }
    }

    /// Version of the content the sources of the catalog are imported from, for an origin that has been read and
    /// has a version.
    @Transient
    var version: String? {
        (try? origin)?.version
    }

    /// Version of the content the catalog can be updated to, when the last check found one.
    @Transient
    var updateVersion: String? {
        (try? update)?.version
    }

    /// Origin that is indexed, with its folder or file found again from the bookmark.
    ///
    /// The origin carries the access the user gave to the folder or file, taken with
    /// ``Origin/accessing(isolation:_:)``. It
    /// equals ``origin`` unless the folder or file has moved. An origin that reads from the web is returned as it is.
    /// - Throws: `DecodingError` when the origin can't be decoded, or an error if its folder or file can't be found.
    @Transient
    var accessibleOrigin: Origin {
        get throws {
            let origin = try origin
            if let bookmarkData {
                return try origin.resolving(bookmarkData: bookmarkData).origin
            } else {
                return origin
            }
        }
    }
}
