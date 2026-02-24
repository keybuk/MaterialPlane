//
//  Dungeon.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import FifthEdition
import Foundation
import OrderedCollections

@Observable
final class Dungeon: Identifiable {
    typealias ID = UUID
    let id: ID

    /// Size of the grid.
    ///
    /// Each grid square represents a 5 ft square.
    var gridSize = CGSize.square(50)

    var maps: OrderedDictionary<Map.ID, Map> = [:]
    var tokens: OrderedDictionary<Token.ID, Token> = [:]

    var selectedTokens: Set<Token.ID> = []

    /// Object that the dungeon uses to support undo/redo actions.
    @ObservationIgnored var undoManager: UndoManager?

    init(id: UUID = UUID()) {
        self.id = id
    }

    // MARK: - Editing

    // MARK: Maps

    /// Add map to the dungeon from a security scoped URL.
    /// - Parameter url: URL containing the map file.
    /// - Returns: Map added to dungeon.
    ///
    /// The contents of ``url`` are copied to a temporary directory until the dungeon is saved.
    ///
    /// Registers an undoable action.
    @discardableResult
    func addMap(fromSecurityScopedResource url: URL) throws -> Map {
        let map = try Map(fromSecurityScopedResource: url)
        addMap(map)

        return map
    }

    /// Add map to the dungeon.
    /// - Parameter map: Map to add.
    ///
    /// Registers an undoable action.
    private func addMap(_ map: Map) {
        guard maps[map.id] == nil else { return }

        maps[map.id] = map

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.removeMap(map)
        }
        undoManager?.setActionName("Import Map")
    }

    /// Remove map from the dungeon.
    /// - Parameter map: Remove map.
    ///
    /// Registers an undoable action.
    func removeMap(_ map: Map) {
        guard maps[map.id] != nil else { return }

        maps.removeValue(forKey: map.id)

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.addMap(map)
        }
        undoManager?.setActionName("Import Map")
    }

    /// Change a map's scale and anchor point.
    /// - Parameters:
    ///   - map: Map to change.
    ///   - scale: New scale factor.
    ///   - anchorPoint: New anchor point.
    ///
    /// Registers an undoable action.
    func scaleMap(_ map: Map, scale: CGSize, anchorPoint: CGPoint) {
        guard maps[map.id] != nil else { return }

        maps[map.id]!.scale = scale
        maps[map.id]!.anchorPoint = anchorPoint

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.scaleMap(map, scale: map.scale, anchorPoint: map.anchorPoint)
        }
        undoManager?.setActionName("Scale Map")
    }

    // MARK: Tokens

    /// Add token to the dungeon for a creature.
    ///   - creature: Creature to add to the dungeon.
    ///   - position: Position to place token.
    /// - Returns: Token added to dungeon.
    ///
    /// Registers an undoable action.
    @discardableResult
    func addToken(for creature: Creature, at position: CGPoint = .zero) throws -> Token {
        var token = try Token(creature: creature)
        token.position = position
        token.size = gridSize * CGFloat(creature.gridSquares)

        addToken(token)

        return token
    }

    /// Add token to the dungeon.
    /// - Parameter token: Token to add.
    ///
    /// Registers an undoable action.
    private func addToken(_ token: Token) {
        guard tokens[token.id] == nil else { return }

        tokens[token.id] = token

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.removeToken(token)
        }
        undoManager?.setActionName("Add Token")
    }

    /// Remove token from the dungeon.
    /// - Parameter token: Token to remove.
    ///
    /// Registers an undoable action.
    func removeToken(_ token: Token) {
        guard tokens[token.id] != nil else { return }

        tokens.removeValue(forKey: token.id)

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.addToken(token)
        }
        undoManager?.setActionName("Add Token")
    }

    // MARK: Selection

    /// Select set of tokens.
    /// - Parameter selection: Set of tokens to select.
    ///
    /// This replaces any previously selected set of tokens with ``selection``.
    ///
    /// Registers an undoable action.
    func selectTokens(_ selection: Set<Token.ID>) {
        guard selection != selectedTokens else { return }

        let selectedTokens = selectedTokens
        self.selectedTokens = selection

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.selectTokens(selectedTokens)
        }
        undoManager?.setActionName("Selection")
    }

    /// Move the selected set of tokens.
    /// - Parameter offset: Offset to move the tokens by.
    ///
    /// Registers an undoable action.
    func moveSelection(by offset: CGSize) {
        for tokenId in selectedTokens {
            guard let token = tokens[tokenId] else { continue }

            tokens[token.id]!.position = token.position + offset
        }

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.moveSelection(by: -offset)
        }
        undoManager?.setActionName("Move")
    }
}

// FIXME: Only for opening a Dungeon in the Player View WindowGroup.
extension Dungeon: Equatable, Hashable {
    static func == (lhs: Dungeon, rhs: Dungeon) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        id.hash(into: &hasher)
    }
}
