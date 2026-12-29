//
//  EntityIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData

/// One piece of content imported from a source, such as a creature or a spell.
///
/// Every kind of content is stored the same way, since a model can't be generic: the kind is recorded beside the
/// encoded content, and ``content(as:)`` decodes it as the type the caller asks for.
@Model
final class EntityIndex {
    /// Raw value of the kind of content.
    var entityRawValue: String

    /// Name of the content.
    var name: String

    /// Source identifier the content comes from.
    var source: String

    /// Edition of the rules the content belongs to.
    var edition: Edition

    /// Content, encoded as JSON.
    var data: Data

    /// Source the content was imported with.
    @Relationship(inverse: \SourceIndex.entityIndexes)
    var sourceIndex: SourceIndex?

    /// Create an index for a piece of content.
    /// - Parameters:
    ///   - content: Content to index.
    ///   - entity: Kind of content it is.
    /// - Throws: `EncodingError` when the content can't be encoded.
    init(_ content: some PublishedContent & Encodable, entity: Entity) throws {
        entityRawValue = entity.rawValue
        name = content.name
        source = content.source
        edition = content.edition
        data = try JSONEncoder().encode(content)
    }

    /// Create an index for a book or an adventure.
    /// - Parameters:
    ///   - corpus: Book or adventure to index.
    ///   - entity: Kind of content it is.
    /// - Throws: `EncodingError` when the book or adventure can't be encoded.
    init(_ corpus: some PublishedCorpus & Encodable, entity: Entity) throws {
        entityRawValue = entity.rawValue
        name = corpus.name
        source = corpus.source
        edition = corpus.edition
        data = try JSONEncoder().encode(corpus)
    }
}

extension EntityIndex {
    /// Kind of content that is indexed.
    @Transient
    var entity: Entity {
        Entity(rawValue: entityRawValue)
    }

    /// Returns the content that is indexed.
    /// - Parameter type: Type of the content, which the caller knows from ``entity``.
    /// - Returns: Content decoded as that type.
    /// - Throws: `DecodingError` when the content isn't of that type, or was encoded in an older format.
    func content<Content: Decodable>(as type: Content.Type = Content.self) throws -> Content {
        try JSONDecoder().decode(type, from: data)
    }
}
