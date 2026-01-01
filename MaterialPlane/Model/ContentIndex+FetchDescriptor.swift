//
//  ContentIndex+FetchDescriptor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import Foundation
import SwiftData

extension ContentIndex {
    /// Fetch descriptor for the given rule index name.
    /// - Parameters:
    ///   - name: name of the rule index.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptor(for name: String) -> FetchDescriptor<ContentIndex> {
        var descriptor = FetchDescriptor<ContentIndex>(
            predicate: #Predicate { $0.name == name },
        )
        descriptor.fetchLimit = 1

        return descriptor
    }

    /// Fetch descriptor for the current imported rule index.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForCurrent() -> FetchDescriptor<ContentIndex> {
        var descriptor = FetchDescriptor<ContentIndex>(
            predicate: #Predicate { $0.isImported == true },
            sortBy: [
                .init(\.createdAt, order: .reverse),
            ]
        )
        descriptor.fetchLimit = 1

        return descriptor
    }

    /// Fetch descriptor for rule indexes still being imported.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForImporting() -> FetchDescriptor<ContentIndex> {
        let descriptor = FetchDescriptor<ContentIndex>(
            predicate: #Predicate { ($0.shouldImport ?? false) == true && $0.isImported == false },
            sortBy: [
                .init(\.createdAt, order: .reverse),
            ]
        )

        return descriptor
    }
}
