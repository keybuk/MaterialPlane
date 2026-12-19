//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import Foundation
import OrderedCollections
import SwiftData
import SwiftUI

/// A dungeon: its maps, the tokens on them, and how the Dungeon Master and Player views see them.
@MainActor
@Observable
final class Dungeon {
    /// Size of the grid.
    ///
    /// Each grid square represents a 5 ft square.
    var gridSize = CGSize.square(50)

    /// Camera position, scale, and rotation for each role.
    var cameras = Cameras()

    /// Maps of the dungeon, in drawing order.
    var maps: OrderedDictionary<Key, Map> = [:]

    /// Tokens of the dungeon, in drawing order.
    var tokens: OrderedDictionary<Key, Token> = [:]

    /// Keys of the selected tokens.
    var selection: OrderedSet<Key> = []

    /// Configuration of the open document, or `nil` if the dungeon isn't being presented as a document.
    @ObservationIgnored let configuration: URLDocumentConfiguration?

    /// Model container of the imported content, used to replace creatures that can't be read from the document, or
    /// `nil` to not replace them.
    @ObservationIgnored let modelContainer: ModelContainer?

    /// URL of the document package most recently read into the dungeon.
    ///
    /// This is the only way to find the assets of a restored document that has never been saved, since that has no
    /// ``configuration``.
    @ObservationIgnored var readSourceURL: URL?

    /// URL that the file of each filename was copied from by the most recent write of the document.
    ///
    /// Held until the package with those files is in place, when the assets with these URLs become assets for the
    /// files in the document.
    @ObservationIgnored var writtenAssetURLs: [String: URL] = [:]

    /// Object that the dungeon uses to support undo/redo actions.
    @ObservationIgnored var undoManager: UndoManager?

    /// Create a dungeon.
    /// - Parameters:
    ///   - configuration: Configuration of the open document, or `nil` if the dungeon isn't being presented as a
    ///     document.
    ///   - modelContainer: Model container of the imported content, used to replace creatures that can't be read from
    ///     the document, or `nil` to not replace them.
    nonisolated init(configuration: URLDocumentConfiguration? = nil, modelContainer: ModelContainer? = nil) {
        self.configuration = configuration
        self.modelContainer = modelContainer
    }
}

extension Dungeon {
    /// Role that a view of the dungeon is shown for.
    enum Role {
        /// Dungeon Master view, for editing and running the dungeon.
        case dungeonMaster

        /// Player view, shown on the table.
        case player
    }
}
