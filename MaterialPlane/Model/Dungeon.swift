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

    var cameraPosition = CGPoint.zero
    var cameraScale = CGSize.zero
    var cameraZRotation: CGFloat = 0

    /// Size of the grid.
    ///
    /// Each grid square represents a 5 ft square.
    var gridSize = CGSize.square(50)

    var assets: [Asset.ID: Asset] = [:]

    var maps: OrderedDictionary<Map.ID, Map> = [:]
    var tokens: OrderedDictionary<Token.ID, Token> = [:]

    /// Object that the dungeon uses to support undo/redo actions.
    @ObservationIgnored var undoManager: UndoManager?

    init(id: UUID = UUID()) {
        self.id = id
        print("id [init] = \(self.id)")
    }

    // MARK: - Editing

    // MARK: Assets

    @discardableResult
    func addAsset(id: Asset.ID = UUID(), fromCache path: String) throws -> Asset {
        let asset = try Asset(id: id, fromCache: path)
        assets[asset.id] = asset
        return asset
    }

    @discardableResult
    func addAsset(id: Asset.ID = UUID(), fromSecurityScopedResource url: URL) throws -> Asset {
        let asset = try Asset(id: id, fromSecurityScopedResource: url)
        assets[asset.id] = asset
        return asset
    }

    // MARK: Maps

    @discardableResult
    func addMap(id: Map.ID = UUID(), fromSecurityScopedResource url: URL, at position: CGPoint = .zero) throws -> Map {
        let asset = try addAsset(fromSecurityScopedResource: url)
        return try addMap(id: id, from: asset, at: position)
    }

    @discardableResult
    func addMap(id: Map.ID = UUID(), from asset: Asset, at position: CGPoint = .zero) throws -> Map {
        var map = Map(id: id, assetId: asset.id)
        map.position = position

        maps[map.id] = map

        undoManager?.registerUndo(withTarget: self) { dungeon in
            do {
                try dungeon.removeMap(map)
            } catch {
                // FIXME: Don't crash here
                fatalError("\(error.localizedDescription)")
            }
        }
        undoManager?.setActionName("Import Map")
        return map
    }

    func removeMap(_ map: Map) throws {
        // FIXME: Cleanup the asset.
        maps.removeValue(forKey: map.id)

        undoManager?.registerUndo(withTarget: self) { dungeon in
            guard let asset = dungeon.assets[map.assetId] else { return }
            do {
                try dungeon.addMap(id: map.id, from: asset, at: map.position)
            } catch {
                // FIXME: Don't crash here.
                fatalError("\(error.localizedDescription)")
            }
        }
        undoManager?.setActionName("Import Map")
    }

    /// Change a map's scale and anchor point.
    /// - Parameters:
    ///   - id: Identifier of map to change.
    ///   - scale: New scale factor.
    ///   - anchorPoint: New anchor point.
    func scaleMap(_ id: Map.ID, scale: CGSize, anchorPoint: CGPoint) {
        guard let map = maps[id] else { return }

        maps[map.id]!.scale = scale
        maps[map.id]!.anchorPoint = anchorPoint

        undoManager?.registerUndo(withTarget: self) { dungeon in
            dungeon.scaleMap(map.id, scale: map.scale, anchorPoint: map.anchorPoint)
        }
        undoManager?.setActionName("Scale Map")
    }

    // MARK: Tokens

    @discardableResult
    func addToken(id: Token.ID = UUID(), for creature: Creature, at position: CGPoint = .zero) throws -> Token {
        guard let tokenPath = creature.tokenPath else {
            throw CocoaError(.fileNoSuchFile)
        }

        let asset = try addAsset(fromCache: tokenPath)

        var token = Token(id: id, assetId: asset.id, creature: creature)
        token.position = position

        tokens[token.id] = token

        undoManager?.registerUndo(withTarget: self) { dungeon in
            do {
                try dungeon.removeToken(token)
            } catch {
                // FIXME: Don't crash here
                fatalError("\(error.localizedDescription)")
            }
        }
        undoManager?.setActionName("Add Token")

        return token
    }

    func removeToken(_ token: Token) throws {
        assets.removeValue(forKey: token.assetId)
        tokens.removeValue(forKey: token.id)

        undoManager?.registerUndo(withTarget: self) { dungeon in
            do {
                try dungeon.addToken(id: token.id, for: token.creature!, at: token.position)
            } catch {
                // FIXME: Don't crash here.
                fatalError("\(error.localizedDescription)")
            }
        }
        undoManager?.setActionName("Add Token")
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
