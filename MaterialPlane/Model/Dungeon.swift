//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import Combine
import CoreGraphics
import FifthEdition
import Foundation
import OrderedCollections

final class Dungeon: ObservableObject {
    nonisolated enum Role {
        case dungeonMaster
        case player
    }

    nonisolated struct Cameras {
        private var cameras: [Role: Camera] = [:]

        subscript(_ role: Role) -> Camera {
            get { cameras[role, default: Camera()] }
            set { cameras[role] = newValue }
        }
    }

    /// Identifying key for maps and tokens.
    typealias Key = UUID

    /// Size of the grid.
    ///
    /// Each grid square represents a 5 ft square.
    @Published var gridSize = CGSize.square(50)

    /// Camera position, scale, and rotation for each role.
    @Published var camera = Cameras()

    @Published var maps: OrderedDictionary<Key, Map> = [:]
    @Published var tokens: OrderedDictionary<Key, Token> = [:]

    @Published var selection: OrderedSet<Key> = []

    /// Object that the dungeon uses to support undo/redo actions.
    var undoManager: UndoManager?

    // MARK: Maps

    /// Add map from a security scoped URL.
    /// - Parameter url: URL containing the map.
    /// - Returns: Key of map added.
    ///
    /// Registers an undoable action.
    @discardableResult
    func addMap(fromSecurityScopedResource url: URL) throws -> Key {
        let map = try Map(fromSecurityScopedResource: url)
        return addMaps([map], actionName: "Import Map").first!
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
                 actionName: String = "Add Maps")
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
                    actionName: String = "Remove Maps")
        -> [Map]
    {
        let removedMaps = keys.compactMap { key in
            maps.removeValue(forKey: key)
        }

        if !removedMaps.isEmpty {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.addMaps(removedMaps, forKeys: keys, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        return removedMaps
    }

    /// Change a map's scale and anchor point.
    /// - Parameters:
    ///   - key: Key of map to change.
    ///   - scale: New scale factor.
    ///   - anchorPoint: New anchor point.
    /// - Returns: Original Map or `nil` if not found.
    ///
    /// Registers an undoable "Scale Map" action.
    @discardableResult
    func scaleMap(_ key: Key, scale: CGSize, anchorPoint: CGPoint) -> Map? {
        let oldMap = maps.updateValue(forKey: key) { map in
            map.scale = scale
            map.anchorPoint = anchorPoint
        }

        if let oldMap {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.scaleMap(key, scale: oldMap.scale, anchorPoint: oldMap.anchorPoint)
            }
            undoManager?.setActionName("Scale Map")
        }

        return oldMap
    }

    // MARK: Tokens

    /// Add token for a creature.
    /// - Parameters:
    ///   - creature: Creature to add.
    ///   - position: Position to place token.
    /// - Returns: Key of token added.
    ///
    /// Replaces the selection with the added token.
    ///
    /// Registers an undoable "Add Token" action.
    @discardableResult
    func addToken(forCreature creature: Creature, at position: CGPoint = .zero) -> Key {
        var token = Token(forCreature: creature)
        token.position = position
        token.size = gridSize * CGFloat(creature.gridSquares)

        return addTokens([token], actionName: "Add Token").first!
    }

    /// Add token from a security scoped URL
    /// - Parameters:
    ///   - url: URL containing the token.
    ///   - position: Position to place token.
    /// - Returns: Key of token added.
    ///
    /// Replaces the selection with the added token.
    ///
    /// Registers an undoable "Add Token" action.
    @discardableResult
    func addToken(fromSecurityScopedResource url: URL, at position: CGPoint = .zero) throws -> Key {
        var token = try Token(fromSecurityScopedResource: url)
        token.position = position
        token.size = gridSize

        return addTokens([token], actionName: "Import Token").first!
    }

    /// Return the offset to reposition tokens within a target rect.
    /// - Parameters:
    ///   - tokens: Tokens to be repositioned.
    ///   - targetRect: Rect to position tokens within.
    /// - Returns: Offset to place `tokens` within `targetRect`.
    ///
    /// If all `tokens` would fit within `targetRect`, an offset of `.zero` is returned; otherwise the returned
    /// offset centers the tokens within `targetRect`.
    private func offsetPositioning(_ tokens: [Token], within targetRect: CGRect) -> CGSize {
        // Use the original positions of tokens if they would all fit within the target rect.
        print("targetRect = \(targetRect)")
        if tokens.allSatisfy({ targetRect.contains($0.frame) }) {
            return .zero
        }

        // Otherwise calculate the offset to reposition tokens into the middle of the target rect, while retaining
        // their relative positions to the grid. To do this we pick on any token (the first is most convenient) and
        // get the nearest grid point to it, then the offset of that from the center of the rect containing them all,
        guard let firstToken = tokens.first else { return .zero }
        let tokensRect = tokens.dropFirst().reduce(into: firstToken.frame) { rect, token in
            rect = rect.union(token.frame)
        }
        let tokensPoint = firstToken.position.snapTo(gridSize)
        let tokensOffset = tokensPoint - tokensRect.mid

        print("tokensRect ← \(tokensRect)")
        print("tokensPoint ← \(tokensPoint)")

        // Now we take that same offset relative to the target rect, and snap it to the grid. The difference between
        // the two points is the offset to apply to all the tokens to get pleasingly centered positioning, while
        // maintaining relative positions to each other and the grid.
        let targetPoint = (targetRect.mid + tokensOffset).snapTo(gridSize)

        print("targetPoint ← \(targetPoint)")

        return targetPoint - tokensPoint
    }

    /// Add tokens.
    /// - Parameters:
    ///   - tokens: Tokens to add.
    ///   - keys: Keys to use for tokens.
    ///   - rect: Rect to add tokens into.
    ///   - selection: Keys to select after adding.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Keys of tokens added.
    ///
    /// When `rect` is not `nil`, tokens are added in their original positions if they would all fit within `rect`,
    /// otherwise they are added centered within `rect`.
    ///
    /// Replaces the selection with `selection` if non-`nil`, otherwise with the added tokens.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func addTokens(_ tokens: [Token],
                   forKeys keys: OrderedSet<Key>? = nil,
                   within rect: CGRect? = nil,
                   selecting selection: OrderedSet<Key>? = nil,
                   actionName: String = "Add Tokens")
        -> OrderedSet<Key>
    {
        let offset = rect.map { offsetPositioning(tokens, within: $0) }

        let keys = keys ?? OrderedSet(tokens.map { _ in Key() })
        for (key, token) in zip(keys, tokens) {
            self.tokens.updateValue(forKey: key, default: token) { token in
                if let offset {
                    print("\(token.position) → \(token.position + offset)")
                    token.position += offset
                }
            }
        }

        let oldSelection = self.selection
        self.selection = selection ?? keys

        if !keys.isEmpty {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.removeTokens(keys, selecting: oldSelection, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        return keys
    }

    /// Remove tokens.
    /// - Parameters:
    ///   - keys: Keys of tokens to remove.
    ///   - selection: Keys to select after removing.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Tokens removed.
    ///
    /// Replaces the selection with `selection` if non-`nil`, otherwise removes `keys` from the selected set of tokens.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func removeTokens(_ keys: OrderedSet<Key>,
                      selecting selection: OrderedSet<Key>? = nil,
                      actionName: String = "Remove Tokens")
        -> [Token]
    {
        let removedTokens = keys.compactMap { key in
            tokens.removeValue(forKey: key)
        }

        let oldSelection = self.selection
        if let selection {
            self.selection = selection
        } else {
            self.selection.subtract(keys)
        }

        if !removedTokens.isEmpty {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.addTokens(
                    removedTokens,
                    forKeys: keys,
                    selecting: oldSelection,
                    actionName: actionName,
                )
            }
            undoManager?.setActionName(actionName)
        }

        return removedTokens
    }

    /// Move tokens.
    /// - Parameters:
    ///   - keys: Keys of tokens to move.
    ///   - offset: Offset to move the tokens by.
    /// - Returns: The original tokens.
    ///
    /// Registers an undoable "Move" action.
    @discardableResult
    func moveTokens(_ keys: OrderedSet<Key>, by offset: CGSize) -> [Token] {
        let movedTokens = keys.compactMap { key in
            tokens.updateValue(forKey: key) { token in
                token.position += offset
            }
        }

        if !movedTokens.isEmpty {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.moveTokens(keys, by: -offset)
            }
            undoManager?.setActionName("Move")
        }

        return movedTokens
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
            undoManager?.setActionName("Selection")
        }

        return oldSelection
    }
}
