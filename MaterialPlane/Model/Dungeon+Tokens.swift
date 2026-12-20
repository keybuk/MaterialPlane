//
//  Dungeon+Tokens.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/18/25.
//

import CoreGraphics
import FifthEdition
import Foundation
import OrderedCollections
import OSLog

extension Dungeon {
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

        return addTokens(
            [token],
            actionName: String(localized: "Add Token", comment: "Undo action name for adding a creature token."),
        ).first!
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

        return addTokens(
            [token],
            actionName: String(
                localized: "Import Token",
                comment: "Undo action name for importing a token from a file.",
            ),
        ).first!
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
        Logger.document.debug("targetRect = \(String(describing: targetRect), privacy: .public)")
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

        Logger.document.debug("tokensRect ← \(String(describing: tokensRect), privacy: .public)")
        Logger.document.debug("tokensPoint ← \(String(describing: tokensPoint), privacy: .public)")

        // Now we take that same offset relative to the target rect, and snap it to the grid. The difference between
        // the two points is the offset to apply to all the tokens to get pleasingly centered positioning, while
        // maintaining relative positions to each other and the grid.
        let targetPoint = (targetRect.mid + tokensOffset).snapTo(gridSize)

        Logger.document.debug("targetPoint ← \(String(describing: targetPoint), privacy: .public)")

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
                   actionName: String = String(localized: "Add Tokens", comment: "Undo action name for adding tokens."))
        -> OrderedSet<Key>
    {
        let offset: CGSize? = if let rect { offsetPositioning(tokens, within: rect) } else { nil }

        let keys = keys ?? OrderedSet(tokens.map { _ in Key() })
        for (key, token) in zip(keys, tokens) {
            self.tokens.updateValue(forKey: key, default: token) { token in
                if let offset {
                    let position = token.position
                    Logger.document.debug(
                        "\(String(describing: position), privacy: .public) → \(String(describing: position + offset), privacy: .public)",
                    )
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
                      actionName: String = String(
                          localized: "Remove Tokens",
                          comment: "Undo action name for removing tokens.",
                      ))
        -> [Token]
    {
        // Stage the assets so that undo can still find them after the document has been saved without them.
        let removedTokens = keys.compactMap { key in
            tokens.removeValue(forKey: key)
        }.map { token in
            var token = token
            if let asset = token.asset {
                token.asset = stage(asset)
            }
            return token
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
            undoManager?.setActionName(String(
                localized: "Move",
                comment: "Undo action name for moving the selected tokens.",
            ))
        }

        return movedTokens
    }
}
