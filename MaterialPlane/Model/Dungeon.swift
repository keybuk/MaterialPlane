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

    nonisolated enum Role {
        case dungeonMaster
        case player
    }

    /// Size of the grid.
    ///
    /// Each grid square represents a 5 ft square.
    var gridSize = CGSize.square(50)

    var maps: OrderedDictionary<Map.ID, Map> = [:]
    var tokens: OrderedDictionary<Token.ID, Token> = [:]

    /// Camera position, scale, and rotation for each role.
    var camera: [Role: Camera] = [
        .dungeonMaster: Camera(),
        .player: Camera(),
    ]

    var selectedTokens: Set<Token.ID> = []

    /// Object that the dungeon uses to support undo/redo actions.
    @ObservationIgnored var undoManager: UndoManager?

    init(id: UUID = UUID()) {
        self.id = id
    }

    // MARK: Maps

    /// Add map from a security scoped URL.
    /// - Parameter url: URL containing the map.
    /// - Returns: Map added.
    ///
    /// The contents of `url` are copied to a temporary directory until the dungeon is saved.
    ///
    /// Registers an undoable action.
    @discardableResult
    func addMap(fromSecurityScopedResource url: URL) throws -> Map {
        let map = try Map(fromSecurityScopedResource: url)
        return addMaps([map], actionName: "Import Map").first!
    }

    /// Add maps to the dungeon.
    /// - Parameters:
    ///   - maps: Maps to add.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Maps added.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func addMaps(_ maps: [Map], actionName: String = "Add Maps") -> [Map] {
        var maps = maps
        for index in maps.indices {
            if let existingMap = self.maps[maps[index].id] {
                maps[index].id = UUID()
                print("\(existingMap.id) → \(maps[index].id)")
            }

            self.maps[maps[index].id] = maps[index]
        }

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.removeMaps(Set(maps.map(\.id)), actionName: actionName)
        }
        undoManager?.setActionName(actionName)

        return maps
    }

    /// Remove maps.
    /// - Parameters:
    ///   - mapIds: Maps to remove.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Maps removed.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func removeMaps(_ mapIds: Set<Map.ID>,
                    actionName: String = "Remove Maps")
        -> [Map]
    {
        let removedMaps = mapIds.compactMap { mapId in
            maps.removeValue(forKey: mapId)
        }

        if !removedMaps.isEmpty {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.addMaps(removedMaps, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        return removedMaps
    }

    /// Change a map's scale and anchor point.
    /// - Parameters:
    ///   - mapId: Map to change.
    ///   - scale: New scale factor.
    ///   - anchorPoint: New anchor point.
    /// - Returns: Updated map.
    ///
    /// Registers an undoable "Scale Map" action.
    @discardableResult
    func scaleMap(_ mapId: Map.ID, scale: CGSize, anchorPoint: CGPoint) -> Map? {
        guard let map = maps[mapId] else { return nil }

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.scaleMap(map.id, scale: map.scale, anchorPoint: map.anchorPoint)
        }
        undoManager?.setActionName("Scale Map")

        maps[map.id]!.scale = scale
        maps[map.id]!.anchorPoint = anchorPoint

        return maps[map.id]
    }

    // MARK: Tokens

    /// Add token for a creature.
    /// - Parameters:
    ///   - creature: Creature to add.
    ///   - position: Position to place token.
    /// - Returns: Token added.
    ///
    /// Replaces the selected set of tokens with the added token.
    ///
    /// Registers an undoable "Add Token" action.
    @discardableResult
    func addToken(for creature: Creature, at position: CGPoint = .zero) throws -> Token {
        var token = try Token(creature: creature)
        token.position = position
        token.size = gridSize * CGFloat(creature.gridSquares)

        return try addTokens([token], actionName: "Add Token").first!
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
        guard !tokens.isEmpty else { return .zero }

        // Use the original positions of tokens if they would all fit within the target rect.
        print("targetRect = \(targetRect)")
        if tokens.allSatisfy({ targetRect.contains($0.frame) }) {
            return .zero
        }

        // Calculate the offset to reposition tokens into the middle of the target rect.
        let tokensRect = tokens.dropFirst().reduce(into: tokens.first!.frame) { rect, token in
            rect = rect.union(token.frame)
        }
        print("tokensRect ← \(tokensRect)")

        let targetCenter = targetRect.mid.snapTo(gridSize)
        let tokensCenter = tokensRect.mid.snapTo(gridSize)

        print("targetCenter ← \(targetCenter)")
        print("tokensCenter ← \(tokensCenter)")

        return targetCenter - tokensCenter
    }

    /// Add tokens.
    /// - Parameters:
    ///   - tokens: Tokens to add.
    ///   - targetRect: Rect to add tokens into.
    ///   - selection: Set of tokens to select after adding.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Tokens added.
    ///
    /// When `targetRect` is not `nil`, tokens are added in their original positions if they would all fit
    /// within `targetRect`, otherwise they are added centered within `targetRect`.
    ///
    /// Replaces the selected set of tokens with `selection` if non-`nil`, otherwise with the added tokens.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func addTokens(_ tokens: [Token],
                   within targetRect: CGRect? = nil,
                   selecting selection: Set<Token.ID>? = nil,
                   actionName: String = "Add Tokens")
        throws -> [Token]
    {
        let offset = targetRect.map { offsetPositioning(tokens, within: $0) }

        var tokens = tokens
        for index in tokens.indices {
            if let existingToken = self.tokens[tokens[index].id] {
                tokens[index].id = UUID()
                print("\(existingToken.id) → \(tokens[index].id)")
            }

            // FIXME: This is a really gross hack.
            if tokens[index].creature != nil {
                try tokens[index].fixFileWrapper()
            }

            if let offset {
                print("\(tokens[index].position) → \(tokens[index].position + offset)")
                tokens[index].position += offset
            }

            self.tokens[tokens[index].id] = tokens[index]
        }

        undoManager?.registerUndo(withTarget: self) { [selectedTokens = selectedTokens] dungeon in
            dungeon.removeTokens(Set(tokens.map(\.id)), selecting: selectedTokens, actionName: actionName)
        }
        undoManager?.setActionName(actionName)

        if let selection {
            selectedTokens = selection
        } else {
            selectedTokens = Set(tokens.map(\.id))
        }

        return tokens
    }

    /// Remove tokens.
    /// - Parameters:
    ///   - tokenIds: Tokens to remove.
    ///   - selection: Set of tokens to select after removing.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Tokens removed.
    ///
    /// Replaces the selected set of tokens with `selection` if non-`nil`, otherwise removes `tokens` from the
    /// selected set of tokens.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func removeTokens(_ tokenIds: Set<Token.ID>,
                      selecting selection: Set<Token.ID>? = nil,
                      actionName: String = "Remove Tokens")
        -> [Token]
    {
        let removedTokens = tokenIds.compactMap { tokenId in
            tokens.removeValue(forKey: tokenId)
        }

        if !removedTokens.isEmpty {
            undoManager?.registerUndo(withTarget: self) { [selectedTokens = selectedTokens] dungeon in
                _ = try? dungeon.addTokens(removedTokens, selecting: selectedTokens, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        if let selection {
            selectedTokens = selection
        } else {
            selectedTokens.subtract(removedTokens.map(\.id))
        }

        return removedTokens
    }

    /// Move tokens.
    /// - Parameters:
    ///   - tokenIds: Tokens to move.
    ///   - offset: Offset to move the tokens by.
    /// - Returns: Tokens moved.
    ///
    /// Registers an undoable "Move" action.
    @discardableResult
    func moveTokens(_ tokenIds: Set<Token.ID>, by offset: CGSize) -> [Token] {
        let movedTokens = tokenIds.compactMap { tokenId in
            tokens[tokenId]?.position += offset
            return tokens[tokenId]
        }
        guard !movedTokens.isEmpty else { return movedTokens }

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.moveTokens(tokenIds, by: -offset)
        }
        undoManager?.setActionName("Move")

        return movedTokens
    }

    /// Select set of tokens.
    /// - Parameter selection: Set of tokens to select.
    ///
    /// Replaces the selected set of tokens with `selection`.
    ///
    /// Registers an undoable "Selection" action.
    func selectTokens(_ selection: Set<Token.ID>) {
        guard selection != selectedTokens else { return }

        undoManager?.registerUndo(withTarget: self) { [selectedTokens = selectedTokens] dungeon in
            dungeon.selectTokens(selectedTokens)
        }

        selectedTokens = selection

        undoManager?.setActionName("Selection")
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
