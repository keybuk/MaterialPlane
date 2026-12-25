//
//  EntityIndex+FetchDescriptor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import FifthEdition
import Foundation
import SwiftData

extension EntityIndex {
    /// Fetch descriptor for the imported content of a kind, by name.
    ///
    /// Content of sources imported in an older format is not returned.
    /// - Parameter entity: Kind of content.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptor(entity: Entity) -> FetchDescriptor<EntityIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = SourceIndex.currentFormat
        let entityRawValue = entity.rawValue
        return FetchDescriptor<EntityIndex>(
            predicate: #Predicate {
                $0.entityRawValue == entityRawValue
                    && ($0.sourceIndex?.isImported ?? false) && ($0.sourceIndex?.format ?? 0) == currentFormat
            },
            sortBy: [
                .init(\.name),
                .init(\.source),
            ],
        )
    }

    /// Fetch descriptor for the imported content of a kind with the given name and source.
    ///
    /// Content of sources imported in an older format is not returned.
    /// - Parameters:
    ///   - entity: Kind of content.
    ///   - name: Name of the content.
    ///   - source: Source identifier the content comes from.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptor(entity: Entity, name: String, source: String) -> FetchDescriptor<EntityIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = SourceIndex.currentFormat
        let entityRawValue = entity.rawValue
        var descriptor = FetchDescriptor<EntityIndex>(
            predicate: #Predicate {
                $0.entityRawValue == entityRawValue && $0.name == name && $0.source == source
                    && ($0.sourceIndex?.isImported ?? false) && ($0.sourceIndex?.format ?? 0) == currentFormat
            },
        )
        descriptor.fetchLimit = 1
        return descriptor
    }
}
