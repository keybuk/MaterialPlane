//
//  ContentIndex+FetchDescriptor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/25.
//

import Foundation
import SwiftData

extension ContentIndex {
    /// Fetch descriptor for all rule indexes.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForAll() -> FetchDescriptor<ContentIndex> {
        FetchDescriptor<ContentIndex>(sortBy: [
            .init(\.createdAt, order: .reverse),
        ])
    }

    /// Fetch descriptor for the given rule index name.
    /// - Parameters:
    ///   - name: name of the rule index.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptor(for name: String) -> FetchDescriptor<ContentIndex> {
        var descriptor = FetchDescriptor<ContentIndex>(predicate: #Predicate { $0.name == name })
        descriptor.fetchLimit = 1

        return descriptor
    }

    /// Fetch descriptor for the current imported rule index.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForCurrent() -> FetchDescriptor<ContentIndex> {
        var descriptor = FetchDescriptor<ContentIndex>(predicate: #Predicate { $0.isImported == true },
                                                       sortBy: [
                                                           .init(\.createdAt, order: .reverse),
                                                       ])
        descriptor.fetchLimit = 1

        return descriptor
    }

    /// Fetch descriptor for rule indexes that haven't been imported.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForUnimported() -> FetchDescriptor<ContentIndex> {
        FetchDescriptor<ContentIndex>(predicate: #Predicate { $0.isImported == false },
                                      sortBy: [
                                          .init(\.createdAt, order: .reverse),
                                      ])
    }
}
