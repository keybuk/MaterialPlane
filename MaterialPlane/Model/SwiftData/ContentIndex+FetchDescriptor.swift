//
//  ContentIndex+FetchDescriptor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import Foundation
import SwiftData

extension ContentIndex {
    /// Fetch descriptor for all content indexes.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForAll() -> FetchDescriptor<ContentIndex> {
        FetchDescriptor<ContentIndex>(
            sortBy: [
                .init(\.createdAt, order: .reverse),
            ],
        )
    }

    /// Fetch descriptor for the given content index name.
    /// - Parameters:
    ///   - name: name of the content index.
    /// - Returns: FetchDescriptor.
    ///
    /// Content of that name imported in an older format is not returned.
    static func fetchDescriptor(for name: String) -> FetchDescriptor<ContentIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = ContentIndex.currentFormat
        var descriptor = FetchDescriptor<ContentIndex>(
            predicate: #Predicate { $0.name == name && (!$0.isImported || $0.format == currentFormat) },
        )
        descriptor.fetchLimit = 1

        return descriptor
    }

    /// Fetch descriptor for the given content index name, imported in an older format.
    /// - Parameters:
    ///   - name: name of the content index.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForOlderFormat(of name: String) -> FetchDescriptor<ContentIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = ContentIndex.currentFormat
        var descriptor = FetchDescriptor<ContentIndex>(
            predicate: #Predicate { $0.name == name && $0.isImported && $0.format != currentFormat },
        )
        descriptor.fetchLimit = 1

        return descriptor
    }

    /// Fetch descriptor for the current imported content index.
    /// - Returns: FetchDescriptor.
    ///
    /// Content imported in an older format is not current.
    static func fetchDescriptorForCurrent() -> FetchDescriptor<ContentIndex> {
        // Predicates can't reference static properties, so capture the format as a local value.
        let currentFormat = ContentIndex.currentFormat
        var descriptor = FetchDescriptor<ContentIndex>(
            predicate: #Predicate { $0.isImported == true && $0.format == currentFormat },
            sortBy: [
                .init(\.createdAt, order: .reverse),
            ],
        )
        descriptor.fetchLimit = 1

        return descriptor
    }

    /// Fetch descriptor for content indexes that haven't been imported.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForUnimported() -> FetchDescriptor<ContentIndex> {
        FetchDescriptor<ContentIndex>(
            predicate: #Predicate { $0.isImported == false },
            sortBy: [
                .init(\.createdAt, order: .reverse),
            ],
        )
    }
}
