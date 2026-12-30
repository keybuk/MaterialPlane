//
//  SourceIndex.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData

/// Source imported from an origin, and the content imported from it.
///
/// A source being imported is staged: it is in the store with its content, but ``isImported`` is `false` until the
/// whole batch it belongs to is committed. Updating a source stages a second index beside the imported one, which
/// replaces it when committed, so the content the app reads never holds half of an import.
@Model
final class SourceIndex {
    /// Format of the content imported by this version of the app.
    ///
    /// Increase this when a FifthEdition update changes how content is encoded, so that content imported before
    /// can't be read. A source imported in an older format is offered again as an update.
    static let currentFormat = 1

    /// Source identifier, such as `"XMM"`.
    var identifier: String

    /// Name of the source.
    var name: String

    /// Date of publication, where known.
    var published: Date?

    /// Source as its catalog listed it, encoded as JSON.
    var sourceData: Data

    /// Version of the catalog the source was imported from, for an origin that has one.
    var version: String?

    /// Format of the imported content.
    var format: Int

    /// Whether the source has been imported, rather than being staged by an import still running.
    var isImported: Bool = false

    /// Whether the source was imported because another requires it, rather than chosen by the user.
    var isRequired: Bool

    /// Identifiers of the sources this one requires.
    var requirements: [String]

    /// Raw values of the kinds of content the source holds that this version of the app couldn't import.
    var skippedEntityRawValues = [String]()

    /// Paths of the artwork of the source, such as its cover and the tokens of its creatures, from the root of the
    /// images of its origin.
    var artworkPaths = Set<String>()

    /// Content imported from the source.
    @Relationship(deleteRule: .cascade)
    var entityIndexes = [EntityIndex]()

    /// Maps imported from the text of the book or adventure of the source.
    @Relationship(deleteRule: .cascade)
    var mapIndexes = [MapIndex]()

    /// Origin the source was imported from.
    @Relationship(inverse: \OriginIndex.sourceIndexes)
    var originIndex: OriginIndex?

    /// Create an index for a source, staged until it is committed.
    /// - Parameters:
    ///   - source: Source to index, as its catalog lists it.
    ///   - version: Version of the catalog, for an origin that has one.
    ///   - isRequired: Whether the source is imported because another requires it.
    ///   - requirements: Identifiers of the sources this one requires.
    /// - Throws: `EncodingError` when the source can't be encoded.
    init(_ source: Source, version: String? = nil, isRequired: Bool = false, requirements: [String] = []) throws {
        identifier = source.identifier
        name = source.name
        published = source.published
        sourceData = try JSONEncoder().encode(source)
        self.version = version
        format = Self.currentFormat
        self.isRequired = isRequired
        self.requirements = requirements
    }
}

extension SourceIndex {
    /// Source that is indexed, as its catalog listed it.
    /// - Throws: `DecodingError` when the source can't be decoded.
    @Transient
    var source: Source {
        get throws {
            try JSONDecoder().decode(Source.self, from: sourceData)
        }
    }

    /// Kinds of content the source holds that this version of the app couldn't import.
    ///
    /// A later version that can import one of them offers the source again as an update.
    @Transient
    var skippedEntities: Set<Entity> {
        get { Set(skippedEntityRawValues.map(Entity.init(rawValue:))) }
        set { skippedEntityRawValues = newValue.map(\.rawValue).sorted() }
    }
}
