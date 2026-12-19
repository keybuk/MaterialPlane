//
//  Token+Codable.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 1/24/26.
//

import FifthEdition
import Foundation
import SwiftData

extension Token: Codable {
    enum CodingKeys: String, CodingKey {
        case position
        case size
        case rotation
        case creature
        case token
    }

    enum CreatureCodingKeys: String, CodingKey {
        case name
        case source
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        position = try container.decode(CGPoint.self, forKey: .position)
        size = try container.decode(CGSize.self, forKey: .size)
        rotation = try container.decode(CGFloat.self, forKey: .rotation)
        do {
            creature = try container.decodeIfPresent(Creature.self, forKey: .creature)
        } catch let error as DecodingError {
            // A creature saved by an older version of FifthEdition can't be decoded, so it's replaced with the imported
            // creature of the same name and source.
            guard let modelContainer = decoder.userInfo[.modelContainer] as? ModelContainer else { throw error }

            let creatureContainer = try container.nestedContainer(keyedBy: CreatureCodingKeys.self, forKey: .creature)
            creature = try ModelContext(modelContainer).importedCreature(
                name: creatureContainer.decode(String.self, forKey: .name),
                source: creatureContainer.decode(String.self, forKey: .source),
            )
        }

        if let token = try container.decodeIfPresent(String.self, forKey: .token) {
            asset = .filename(token)
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(position, forKey: .position)
        try container.encode(size, forKey: .size)
        try container.encode(rotation, forKey: .rotation)
        try container.encodeIfPresent(creature, forKey: .creature)
        try container.encodeIfPresent(asset?.name, forKey: .token)
    }
}

extension Token {
    /// Error replacing a creature that can't be decoded with the imported creature.
    enum CreatureError: LocalizedError {
        /// No 5eTools content is imported in the current format.
        case notImported

        /// The imported content has no creature with the name and source.
        case missing(name: String, source: String)

        var errorDescription: String? {
            switch self {
            case .notImported:
                String(localized: "5eTools hasn't finished importing. Open the dungeon again once it has.")
            case let .missing(name, source):
                String(localized: "The creature \(name) (\(source)) isn't in the imported 5eTools content.")
            }
        }
    }
}

private extension ModelContext {
    /// Returns the imported creature with the given name and source.
    /// - Parameters:
    ///   - name: Name of the creature.
    ///   - source: Source of the creature.
    /// - Returns: Imported creature.
    /// - Throws: ``Token/CreatureError`` if no content is imported in the current format, or it has no such
    ///   creature.
    func importedCreature(name: String, source: String) throws -> Creature {
        guard try fetchCount(ContentIndex.fetchDescriptorForCurrent()) > 0 else {
            throw Token.CreatureError.notImported
        }
        guard let creatureIndex = try fetch(CreatureIndex.fetchDescriptor(name: name, source: source)).first else {
            throw Token.CreatureError.missing(name: name, source: source)
        }

        return creatureIndex.creature
    }
}
