//
//  Dungeon+Maps.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import Foundation
import OrderedCollections

extension Dungeon {
    /// Add map from a security scoped URL.
    /// - Parameter url: URL containing the map.
    /// - Returns: Key of map added.
    ///
    /// Registers an undoable action.
    @discardableResult
    func addMap(fromSecurityScopedResource url: URL) throws -> Key {
        let map = try Map(fromSecurityScopedResource: url)
        return addMaps(
            [map],
            actionName: String(localized: "Import Map", comment: "Undo action name for importing a map from a file."),
        ).first!
    }

    /// Add maps to the dungeon.
    /// - Parameters:
    ///   - maps: Maps to add.
    ///   - keys: Keys to use for maps.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Keys of maps added.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func addMaps(_ maps: [Map],
                 forKeys keys: OrderedSet<Key>? = nil,
                 actionName: String = String(localized: "Add Maps", comment: "Undo action name for adding maps."))
        -> OrderedSet<Key>
    {
        let keys = keys ?? OrderedSet(maps.map { _ in Key() })
        for (key, map) in zip(keys, maps) {
            self.maps.updateValue(map, forKey: key)
        }

        if !keys.isEmpty {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.removeMaps(keys, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        return keys
    }

    /// Remove maps.
    /// - Parameters:
    ///   - keys: Keys of maps to remove.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Maps removed.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func removeMaps(_ keys: OrderedSet<Key>,
                    actionName: String = String(
                        localized: "Remove Maps",
                        comment: "Undo action name for removing maps.",
                    ))
        -> [Map]
    {
        // Stage the assets so that undo can still find them after the document has been saved without them.
        let removedMaps = keys.compactMap { key in
            maps.removeValue(forKey: key)
        }.map { map in
            var map = map
            if let asset = map.asset {
                map.asset = stage(asset)
            }
            return map
        }

        if !removedMaps.isEmpty {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.addMaps(removedMaps, forKeys: keys, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        return removedMaps
    }

    /// Change a map's reference grid.
    /// - Parameters:
    ///   - key: Key of map to change.
    ///   - grid: New reference grid.
    /// - Returns: Original Map or `nil` if not found.
    ///
    /// Registers an undoable "Scale Map" action.
    @discardableResult
    func setMap(_ key: Key, grid: CGRect?) -> Map? {
        let oldMap = maps.updateValue(forKey: key) { map in
            map.grid = grid
        }

        if let oldMap {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.setMap(key, grid: oldMap.grid)
            }
            undoManager?.setActionName(String(
                localized: "Scale Map",
                comment: "Undo action name for changing the scale of a map.",
            ))
        }

        return oldMap
    }
}
