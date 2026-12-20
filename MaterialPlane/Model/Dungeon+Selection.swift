//
//  Dungeon+Selection.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import Algorithms
import FifthEdition
import Foundation
import OrderedCollections

extension Dungeon {
    /// Creatures of the selected tokens, each only once, sorted by name.
    var selectedCreatures: [Creature] {
        selection
            .compactMap { tokens[$0]?.creature }
            .uniqued()
            .sorted { $0.name < $1.name }
    }

    /// Modify the selection.
    /// - Parameter selection: Keys to select.
    /// - Returns: Original selection.
    ///
    /// Replaces the selection with `selection`.
    ///
    /// Registers an undoable "Selection" action.
    @discardableResult
    func select(_ selection: OrderedSet<Key>) -> OrderedSet<Key> {
        let oldSelection = self.selection
        self.selection = selection

        if selection != oldSelection {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.select(oldSelection)
            }
            undoManager?.setActionName(String(
                localized: "Selection",
                comment: "Undo action name for changing the selection.",
            ))
        }

        return oldSelection
    }
}
