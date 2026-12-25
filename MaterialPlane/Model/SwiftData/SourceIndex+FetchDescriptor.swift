//
//  SourceIndex+FetchDescriptor.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/24/26.
//

import Foundation
import SwiftData

extension SourceIndex {
    /// Fetch descriptor for the imported sources, by name.
    ///
    /// Sources imported in an older format are returned too, since they are still listed, with an update to offer.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForImported() -> FetchDescriptor<SourceIndex> {
        FetchDescriptor<SourceIndex>(
            predicate: #Predicate { $0.isImported },
            sortBy: [
                .init(\.name),
            ],
        )
    }

    /// Fetch descriptor for the imported source with the given identifier.
    /// - Parameter identifier: Source identifier.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForImported(identifier: String) -> FetchDescriptor<SourceIndex> {
        FetchDescriptor<SourceIndex>(
            predicate: #Predicate { $0.identifier == identifier && $0.isImported },
        )
    }

    /// Fetch descriptor for the sources staged by an import that hasn't been committed.
    /// - Returns: FetchDescriptor.
    static func fetchDescriptorForStaged() -> FetchDescriptor<SourceIndex> {
        FetchDescriptor<SourceIndex>(
            predicate: #Predicate { !$0.isImported },
        )
    }
}
