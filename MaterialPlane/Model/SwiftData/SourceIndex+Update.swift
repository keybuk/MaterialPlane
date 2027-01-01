//
//  SourceIndex+Update.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import Foundation
import SwiftData

extension SourceIndex {
    /// Whether the catalog that the source was imported from has an update of it, as the last check of it found.
    var hasUpdate: Bool {
        guard let originIndex else { return false }

        return hasUpdate(at: originIndex.version)
    }

    /// Returns whether a catalog has an update of the source.
    ///
    /// The catalog of the place that the source was imported from has an update when it is of another version than
    /// the source was imported at, when it can be updated to a newer version, such as a later release, or when the
    /// source was imported in an older format. Any other catalog has one only when it is of a later version, or can
    /// be updated to one.
    /// - Parameters:
    ///   - catalog: Catalog that offers the source.
    ///   - update: Origin that the catalog can be updated to, such as a later release, or `nil` when it has none.
    /// - Returns: `true` when importing the source again from the catalog would update it.
    func hasUpdate(in catalog: Catalog, update: Origin?) -> Bool {
        if let origin = try? originIndex?.origin, origin.isSamePlace(as: catalog.origin) {
            hasUpdate(at: catalog.version)
        } else {
            isOlder(than: catalog.version) || isOlder(than: update?.version)
        }
    }

    /// Returns whether the source was imported at an earlier version than another.
    ///
    /// Versions are compared by their numbers, so that 2.9.0 is earlier than 2.10.0.
    /// - Parameter other: Version to compare with, such as that of a catalog.
    /// - Returns: `true` when the source has a version and it is the earlier of the two.
    func isOlder(than other: String?) -> Bool {
        guard let version, let other else { return false }

        return version.compare(other, options: .numeric) == .orderedAscending
    }

    /// Returns whether the catalog that the source was imported from has an update of it.
    /// - Parameter version: Version of the catalog now.
    /// - Returns: `true` when importing the source again from the catalog would update it.
    private func hasUpdate(at version: String?) -> Bool {
        self.version != version || originIndex?.updateData != nil || format < Self.currentFormat
    }
}
