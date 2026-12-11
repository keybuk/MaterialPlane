//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import Foundation
import OrderedCollections
import SwiftUI

@MainActor
@Observable
final class Dungeon {
    enum Role {
        case dungeonMaster
        case player
    }

    /// Size of the grid.
    ///
    /// Each grid square represents a 5 ft square.
    var gridSize = CGSize.square(50)

    /// Camera position, scale, and rotation for each role.
    var camera = Cameras()

    var maps: OrderedDictionary<Key, Map> = [:]
    var tokens: OrderedDictionary<Key, Token> = [:]

    var selection: OrderedSet<Key> = []

    /// Order of tokens in the encounter.
    ///
    /// May contain keys of tokens that have been removed, so that undoing the removal restores them to their place,
    /// and may be missing keys of tokens that have not yet been placed in the order. Use ``encounterOrder`` for the
    /// order of tokens in the dungeon.
    var initiativeOrder: OrderedSet<Key> = []

    /// Object that the dungeon uses to support undo/redo actions.
    @ObservationIgnored var undoManager: UndoManager?

    /// Configuration of the open document, or `nil` if the dungeon isn't being presented as a document.
    @ObservationIgnored let configuration: URLDocumentConfiguration?

    /// URL of the document package most recently read into the dungeon.
    ///
    /// This is the only way to find the assets of a restored document that has never been saved, since that has no
    /// ``configuration``.
    @ObservationIgnored var readSourceURL: URL?

    nonisolated init(configuration: URLDocumentConfiguration? = nil) {
        self.configuration = configuration
    }
}
