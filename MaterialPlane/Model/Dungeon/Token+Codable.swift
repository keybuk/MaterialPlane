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
            // A creature saved by an older version of FifthEdition can't be decoded, so it's replaced with the creature
            // of the same name and source in the Library.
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
        /// The source of the creature isn't imported in the current format.
        case notImported(source: String)

        /// The imported source has no creature with the name.
        case missing(name: String, source: String)

        var errorDescription: String? {
            switch self {
            case let .notImported(source):
                String(localized: "The source \(source) isn't in the Library. Import it, then open the dungeon again.")
            case let .missing(name, source):
                String(localized: "The creature \(name) (\(source)) isn't in the Library.")
            }
        }
    }
}

private extension ModelContext {
    /// Returns the creature with the given name and source in the Library.
    /// - Parameters:
    ///   - name: Name of the creature.
    ///   - source: Source of the creature.
    /// - Returns: Imported creature.
    /// - Throws: ``Token/CreatureError`` if the source isn't imported in the current format, or it has no such
    ///   creature.
    func importedCreature(name: String, source: String) throws -> Creature {
        let descriptor = EntityIndex.fetchDescriptor(entity: .creature, name: name, source: source)
        if let entityIndex = try fetch(descriptor).first {
            return try entityIndex.content()
        }

        // Name the source to import when that is what's missing, since that is something the user can put right.
        let sourceIndexes = try fetch(SourceIndex.fetchDescriptorForImported(identifier: source))
        if sourceIndexes.contains(where: { $0.format == SourceIndex.currentFormat }) {
            throw Token.CreatureError.missing(name: name, source: source)
        } else {
            throw Token.CreatureError.notImported(source: source)
        }
    }
}
