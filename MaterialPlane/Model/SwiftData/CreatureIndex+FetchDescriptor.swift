//
//  CreatureIndex+FetchDescriptor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import Foundation
import SwiftData

extension CreatureIndex {
    /// Fetch descriptor for the imported creature with the given name and source.
    /// - Parameters:
    ///   - name: Name of the creature.
    ///   - source: Source of the creature.
    /// - Returns: FetchDescriptor.
    ///
    /// Creatures of content imported in an older format are not returned.
    static func fetchDescriptor(name: String, source: String) -> FetchDescriptor<CreatureIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = ContentIndex.currentFormat
        var descriptor = FetchDescriptor<CreatureIndex>(
            predicate: #Predicate {
                $0.name == name && $0.source == source
                    && ($0.contentIndex?.isImported ?? false) && ($0.contentIndex?.format ?? 0) == currentFormat
            },
        )
        descriptor.fetchLimit = 1

        return descriptor
    }
}
