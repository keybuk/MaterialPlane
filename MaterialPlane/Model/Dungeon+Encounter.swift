//
//  Dungeon+Encounter.swift
//  MaterialPlane
//

import Foundation
import OrderedCollections
import SwiftUI

extension Dungeon {
    /// Keys of the tokens in the dungeon, in encounter order.
    ///
    /// Tokens in ``initiativeOrder`` come first, in that order, followed by any tokens not yet placed in it, in the
    /// order they were added to the dungeon.
    var encounterOrder: OrderedSet<Key> {
        var order = initiativeOrder.filter { tokens[$0] != nil }
        order.append(contentsOf: tokens.keys)
        return order
    }

    /// Keys of tokens that are out of initiative order.
    ///
    /// Where a token has a higher initiative than the token before it in the encounter order, both tokens are out of
    /// order. Tokens without an initiative are skipped over.
    var outOfOrderInitiatives: Set<Key> {
        var outOfOrder: Set<Key> = []
        var previous: (key: Key, initiative: Int)?
        for key in encounterOrder {
            guard let initiative = tokens[key]?.initiative else { continue }
            if let previous, initiative > previous.initiative {
                outOfOrder.insert(previous.key)
                outOfOrder.insert(key)
            }
            previous = (key, initiative)
        }
        return outOfOrder
    }

    /// Change the order of the encounter.
    /// - Parameter order: Keys of tokens in the new encounter order.
    /// - Returns: The original encounter order.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func setInitiativeOrder(_ order: OrderedSet<Key>,
                            actionName: String = "Reorder Encounter")
        -> OrderedSet<Key>
    {
        let oldOrder = initiativeOrder
        initiativeOrder = order

        if order != oldOrder {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.setInitiativeOrder(oldOrder, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        return oldOrder
    }

    /// Move tokens within the encounter order.
    /// - Parameters:
    ///   - source: Offsets in ``encounterOrder`` of the tokens to move.
    ///   - destination: Offset in ``encounterOrder`` to move the tokens to, before the move.
    ///
    /// The initiatives of the tokens are not changed, so this can place tokens out of initiative order.
    ///
    /// Registers an undoable "Reorder Encounter" action.
    func moveInitiativeOrder(fromOffsets source: IndexSet, toOffset destination: Int) {
        var order = Array(encounterOrder)
        order.move(fromOffsets: source, toOffset: destination)
        setInitiativeOrder(OrderedSet(order))
    }

    /// Set the initiative of a token.
    /// - Parameters:
    ///   - initiative: New initiative, or `nil` to clear it.
    ///   - key: Key of the token to change.
    /// - Returns: The original token, or `nil` if not found.
    ///
    /// When `initiative` is not `nil`, the token is moved in the encounter order to below all tokens with a higher
    /// or equal initiative, and above all tokens with a lower initiative or without one.
    ///
    /// Registers an undoable "Initiative" action.
    @discardableResult
    func setInitiative(_ initiative: Int?, forKey key: Key) -> Token? {
        let oldOrder = initiativeOrder
        let oldToken = tokens.updateValue(forKey: key) { token in
            token.initiative = initiative
        }
        guard let oldToken else { return nil }

        if let initiative {
            var order = encounterOrder
            order.remove(key)
            let index = order.firstIndex { otherKey in
                guard let otherInitiative = tokens[otherKey]?.initiative else { return true }
                return otherInitiative < initiative
            }
            order.insert(key, at: index ?? order.endIndex)
            initiativeOrder = order
        }

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.setInitiative(oldToken.initiative, forKey: key, order: oldOrder)
        }
        undoManager?.setActionName("Initiative")

        return oldToken
    }

    /// Restore the initiative of a token along with the encounter order.
    ///
    /// Registers an undoable "Initiative" action.
    private func setInitiative(_ initiative: Int?, forKey key: Key, order: OrderedSet<Key>) {
        let oldOrder = initiativeOrder
        let oldToken = tokens.updateValue(forKey: key) { token in
            token.initiative = initiative
        }
        guard let oldToken else { return }

        initiativeOrder = order

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.setInitiative(oldToken.initiative, forKey: key, order: oldOrder)
        }
        undoManager?.setActionName("Initiative")
    }

    /// Set the hit points of a token.
    /// - Parameters:
    ///   - hitPoints: New hit points, or `nil` to stop tracking hit points.
    ///   - key: Key of the token to change.
    ///   - actionName: Name of the action associated with the Undo or Redo command.
    /// - Returns: The original token, or `nil` if not found.
    ///
    /// Registers an undoable action named `actionName`.
    @discardableResult
    func setHitPoints(_ hitPoints: Token.HitPoints?,
                      forKey key: Key,
                      actionName: String = "Hit Points")
        -> Token?
    {
        let oldToken = tokens.updateValue(forKey: key) { token in
            token.hitPoints = hitPoints
        }
        guard let oldToken else { return nil }

        if hitPoints != oldToken.hitPoints {
            undoManager?.registerUndo(withTarget: self) { dungeon in
                dungeon.setHitPoints(oldToken.hitPoints, forKey: key, actionName: actionName)
            }
            undoManager?.setActionName(actionName)
        }

        return oldToken
    }

    /// Damage a token.
    /// - Parameters:
    ///   - amount: Hit points of damage.
    ///   - key: Key of the token to damage.
    ///
    /// Does nothing if the token doesn't track hit points.
    ///
    /// Registers an undoable "Damage" action.
    func damage(_ amount: Int, forKey key: Key) {
        guard let hitPoints = tokens[key]?.hitPoints else { return }
        setHitPoints(hitPoints.damaged(by: amount), forKey: key, actionName: "Damage")
    }

    /// Heal a token.
    /// - Parameters:
    ///   - amount: Hit points of healing.
    ///   - key: Key of the token to heal.
    ///
    /// Does nothing if the token doesn't track hit points.
    ///
    /// Registers an undoable "Heal" action.
    func heal(_ amount: Int, forKey key: Key) {
        guard let hitPoints = tokens[key]?.hitPoints else { return }
        setHitPoints(hitPoints.healed(by: amount), forKey: key, actionName: "Heal")
    }

    /// Set the hit point maximum of a token.
    /// - Parameters:
    ///   - maximum: New hit point maximum.
    ///   - key: Key of the token to change.
    ///
    /// Current hit points change by the same amount as the maximum. A token that doesn't track hit points starts
    /// tracking them, at the new maximum.
    ///
    /// Registers an undoable "Hit Point Maximum" action.
    func setHitPointMaximum(_ maximum: Int, forKey key: Key) {
        guard let token = tokens[key] else { return }
        let hitPoints = if let hitPoints = token.hitPoints {
            hitPoints.withMaximum(maximum)
        } else {
            Token.HitPoints(maximum: max(maximum, 0))
        }
        setHitPoints(hitPoints, forKey: key, actionName: "Hit Point Maximum")
    }
}
