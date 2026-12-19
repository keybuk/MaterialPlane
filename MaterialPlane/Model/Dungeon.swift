//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import Combine
import CoreGraphics
import Foundation
import OrderedCollections

@MainActor
final class Dungeon: ObservableObject {
    enum Role {
        case dungeonMaster
        case player
    }

    /// Size of the grid.
    ///
    /// Each grid square represents a 5 ft square.
    @Published var gridSize = CGSize.square(50)

    /// Camera position, scale, and rotation for each role.
    @Published var cameras = Cameras()

    @Published var maps: OrderedDictionary<Key, Map> = [:]
    @Published var tokens: OrderedDictionary<Key, Token> = [:]

    @Published var selection: OrderedSet<Key> = []

    /// Object that the dungeon uses to support undo/redo actions.
    var undoManager: UndoManager?

    nonisolated init() {}
}
