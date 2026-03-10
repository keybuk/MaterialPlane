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

    // MARK: Maps

    /// Add map to the dungeon from a security scoped URL.
    /// - Parameter url: URL containing the map file.
    /// - Returns: Map added to dungeon.
    ///
    /// The contents of `url` are copied to a temporary directory until the dungeon is saved.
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

    /// Add token for a creature.
    /// - Parameters:
    ///   - creature: Creature to add.
    ///   - position: Position to place token.
    /// - Returns: New Token added.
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
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Tokens added.
    ///
    /// When `targetRect` is not `nil`, tokens are added in their original positions if they would all fit
    /// within `targetRect`, otherwise they are added centered within `targetRect`.
    ///
    /// Replaces the selected set of tokens with the added tokens.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func addTokens(_ tokens: [Token],
                   within targetRect: CGRect? = nil,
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

            if tokens[index].fileWrapper == nil {
                try tokens[index].fixFileWrapper()
            }

            if let offset {
                print("\(tokens[index].position) → \(tokens[index].position + offset)")
                tokens[index].position += offset
            }

            self.tokens[tokens[index].id] = tokens[index]
        }

        undoManager?.registerUndo(withTarget: self) { [selectedTokens = selectedTokens] dungeon in
            dungeon.removeTokens(tokens, selecting: selectedTokens, actionName: actionName)
        }

        selectedTokens = Set(tokens.map(\.id))

        undoManager?.setActionName(actionName)

        return tokens
    }

    /// Remove tokens.
    /// - Parameters:
    ///   - tokens: Tokens to remove.
    ///   - selection: Set of tokens to select after removing.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: Tokens removed.
    ///
    /// Replaces the selected set of tokens with `selection`.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func removeTokens(_ tokens: [Token],
                      selecting selection: Set<Token.ID> = [],
                      actionName: String = "Remove Tokens")
        -> [Token]
    {
        let removedTokens = tokens.compactMap { token in
            self.tokens.removeValue(forKey: token.id)
        }

        undoManager?.registerUndo(withTarget: self) { dungeon in
            _ = try? dungeon.addTokens(removedTokens, actionName: actionName)
        }

        selectedTokens = selection

        undoManager?.setActionName(actionName)

        return removedTokens
    }

    /// Move tokens.
    /// - Parameters:
    ///   - tokens: Tokens to move.
    ///   - offset: Offset to move the tokens by.
    /// - Returns: Tokens moved.
    ///
    /// Registers an undoable "Move" action.
    @discardableResult
    func moveTokens(_ tokens: [Token], by offset: CGSize) -> [Token] {
        var tokens = tokens
        for index in tokens.indices {
            tokens[index].position += offset
            if let token = self.tokens[tokens[index].id] {
                self.tokens[token.id] = tokens[index]
            }
        }

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.moveTokens(tokens, by: -offset)
        }

        undoManager?.setActionName("Move")

        return tokens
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
