//
//  ImportProgress.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation
import IdentifiedCollections

/// Batches of sources being imported, for views to show the progress of, and to stop.
@MainActor
@Observable
final class ImportProgress {
    /// Batches that are running, or that failed and haven't been dismissed, in the order they began.
    private(set) var batches: IdentifiedArrayOf<Batch> = []

    /// Returns the batch that is importing a source, if one is.
    ///
    /// A batch that failed is no longer importing its sources.
    /// - Parameters:
    ///   - identifier: Source identifier.
    ///   - origin: Where the source is imported from.
    /// - Returns: Batch that is running with the source in its manifest, or `nil` if there is none.
    func batch(importing identifier: String, from origin: Origin) -> Batch? {
        batches.first { batch in
            batch.error == nil && batch.origin.isSamePlace(as: origin) && batch.manifest.allSources.contains(identifier)
        }
    }

    /// Stop a batch that is running.
    ///
    /// The batch imports nothing, and is removed once its importer has discarded what it staged.
    /// - Parameter batch: Batch to stop.
    func cancel(_ batch: Batch) {
        batch.task.cancel()
    }

    /// Dismiss a batch that failed.
    /// - Parameter batch: Batch to dismiss.
    func dismiss(_ batch: Batch) {
        batches.remove(id: batch.id)
    }

    /// Run a manifest as a batch, which is listed until it finishes, or once it fails, until it is dismissed.
    ///
    /// The batch holds the access the user gave to the folder of the origin for as long as it runs.
    /// - Parameters:
    ///   - manifest: Sources to import.
    ///   - importer: Importer of the catalog that offers the sources.
    /// - Returns: Batch that began.
    @discardableResult
    func run(_ manifest: Manifest, with importer: Importer) -> Batch {
        let id = UUID()
        let manager = ProgressManager(totalCount: 1)
        let origin = importer.catalog.origin
        let task = Task {
            do {
                try await origin.accessing {
                    try await importer.run(manifest, progress: manager.subprogress(assigningCount: 1))
                }
                batches.remove(id: id)
            } catch {
                // A batch that was stopped may end with the error of whatever it was doing at the time.
                if Task.isCancelled {
                    batches.remove(id: id)
                } else {
                    batches[id: id]?.error = error
                }
            }
        }

        // A source that the catalog doesn't offer has no name but its identifier.
        let sources = importer.catalog.sources.filter { manifest.sources.contains($0.identifier) }
        let names = sources.map(\.name) + manifest.sources.subtracting(sources.map(\.identifier)).sorted()

        let batch = Batch(id: id, manifest: manifest, names: names, origin: origin, progress: manager, task: task)
        batches.append(batch)
        return batch
    }
}

extension ImportProgress {
    /// A batch of sources being imported.
    struct Batch: Identifiable, Sendable {
        /// Error that the import failed with, or `nil` while it is running.
        var error: (any Error)?

        /// Identifier of the batch.
        let id: UUID

        /// Sources being imported.
        var manifest: Manifest

        /// Names of the sources chosen to import, in the order their catalog offers them.
        var names: [String]

        /// Where the sources are imported from.
        var origin: Origin

        /// Progress of the import.
        var progress: ProgressManager

        /// Task running the import, which is cancelled to stop it.
        var task: Task<Void, Never>
    }
}
