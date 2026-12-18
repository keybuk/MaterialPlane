//
//  Dungeon+Selection.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import Foundation
import OrderedCollections

extension Dungeon {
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
            undoManager?.setActionName("Selection")
        }

        return oldSelection
    }
}
