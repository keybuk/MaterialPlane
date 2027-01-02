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

    /// Fetch descriptor for the imported content of a kind and an edition whose name contains the text searched for,
    /// by name.
    ///
    /// Content of sources imported in an older format is not returned.
    /// - Parameters:
    ///   - entity: Kind of content.
    ///   - edition: Edition of the rules the content belongs to.
    ///   - searchText: Text to search the names for, or an empty string for all of the content.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptor(entity: Entity, edition: Edition, searchText: String) -> FetchDescriptor<EntityIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = SourceIndex.currentFormat
        let entityRawValue = entity.rawValue
        let edition: Edition? = edition
        let importedPredicate = #Predicate<EntityIndex> {
            $0.entityRawValue == entityRawValue && $0.edition == edition
                && ($0.sourceIndex?.isImported ?? false) && ($0.sourceIndex?.format ?? 0) == currentFormat
        }
        let searchPredicate = #Predicate<EntityIndex> {
            if !searchText.isEmpty {
                $0.name.localizedStandardContains(searchText)
            } else {
                true
            }
        }
        return FetchDescriptor<EntityIndex>(
            predicate: #Predicate {
                importedPredicate.evaluate($0) && searchPredicate.evaluate($0)
            },
            sortBy: [
                .init(\.name),
                .init(\.source),
            ],
        )
    }

    /// Fetch descriptor for the imported content of a kind and a source whose name contains the text searched for, by
    /// name.
    ///
    /// Content of sources imported in an older format is not returned.
    /// - Parameters:
    ///   - entity: Kind of content.
    ///   - source: Source identifier the content comes from.
    ///   - searchText: Text to search the names for, or an empty string for all of the content.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptor(entity: Entity, source: String, searchText: String) -> FetchDescriptor<EntityIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = SourceIndex.currentFormat
        let entityRawValue = entity.rawValue
        let importedPredicate = #Predicate<EntityIndex> {
            $0.entityRawValue == entityRawValue && $0.source == source
                && ($0.sourceIndex?.isImported ?? false) && ($0.sourceIndex?.format ?? 0) == currentFormat
        }
        let searchPredicate = #Predicate<EntityIndex> {
            if !searchText.isEmpty {
                $0.name.localizedStandardContains(searchText)
            } else {
                true
            }
        }
        return FetchDescriptor<EntityIndex>(
            predicate: #Predicate {
                importedPredicate.evaluate($0) && searchPredicate.evaluate($0)
            },
            sortBy: [
                .init(\.name),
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
