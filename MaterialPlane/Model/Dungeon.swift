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

    var assets: [Asset.ID: Asset] = [:]

    var maps: OrderedDictionary<Map.ID, Map> = [:]
    var tokens: OrderedDictionary<Token.ID, Token> = [:]

    init(id: UUID = UUID()) {
        self.id = id
    }

    func addAsset(_ asset: Asset) {
        assets[asset.id] = asset
    }

    @discardableResult
    func addMap(id: Map.ID = UUID(), fromSecurityScopedResource url: URL, at position: CGPoint = .zero) throws -> Map {
        let asset = try Asset(fromSecurityScopedResource: url)
        addAsset(asset)

        var map = Map(id: id, assetId: asset.id)
        map.position = position

        maps[map.id] = map
        return map
    }

    @discardableResult
    func addToken(id: Token.ID = UUID(), for creature: Creature, at position: CGPoint = .zero) throws -> Token {
        guard let tokenPath = creature.tokenPath else {
            throw CocoaError(.fileNoSuchFile)
        }

        let asset = try Asset(fromCache: tokenPath)
        addAsset(asset)

        var token = Token(id: id, assetId: asset.id, creature: creature)
        token.position = position

        tokens[token.id] = token
        return token
    }

    func removeMap(_ map: Map) throws {
        assets.removeValue(forKey: map.assetId)
        maps.removeValue(forKey: map.id)
    }

    func removeToken(_ token: Token) throws {
        assets.removeValue(forKey: token.assetId)
        tokens.removeValue(forKey: token.id)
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
