//
//  RemoveCatalogSheet.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import Foundation
import SwiftData
import SwiftUI

/// Sheet that confirms removing a catalog from the Library, listing the sources that are removed with it.
///
/// The sources are found as soon as the sheet is shown: those added from the catalog, and those of other catalogs
/// that go with them. The sheet also suggests the core rulebooks that no other source of their edition is left to
/// use, each with a checkbox to remove it as well.
struct RemoveCatalogSheet: View {
    /// Action that dismisses the sheet.
    @Environment(\.dismiss) private var dismiss

    /// Batches that are importing sources.
    @Environment(ImportProgress.self) private var importProgress

    /// Model context of the store that the catalog is removed from.
    @Environment(\.modelContext) private var modelContext

    /// Suggested sources that the user ticked, by source identifier.
    @State private var acceptedSources: Set<String> = []

    /// Name of the catalog to remove.
    private let name: String

    /// Origin of the catalog, or `nil` when it can't be read.
    private let origin: Origin?

    /// Identifier of the index of the origin of the catalog.
    private let originID: PersistentIdentifier

    /// Identifiers of the sources that are removed with the catalog, or the error finding or removing them, `nil`
    /// until either is known.
    @State private var result: Result<Set<String>, any Error>?

    /// Sources that have been imported, from any catalog.
    @Query(SourceIndex.fetchDescriptorForImported()) private var sourceIndexes: [SourceIndex]

    /// Identifiers of the core rulebooks that removing the catalog leaves unused, which are suggested.
    @State private var suggestedSources: Set<String> = []

    /// Initialize a sheet that removes a catalog.
    ///
    /// The sheet keeps what it shows of the catalog, since the index can't be read once it is removed.
    /// - Parameter originIndex: Catalog to remove.
    init(originIndex: OriginIndex) {
        name = originIndex.name
        origin = try? originIndex.accessibleOrigin
        originID = originIndex.persistentModelID
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Remove \(name)?")
                .font(.title2)
                .bold()

            switch result {
            case let .success(identifiers):
                let removedIndexes = sourceIndexes.filter { identifiers.contains($0.identifier) }
                if removedIndexes.isEmpty {
                    Text("No sources have been added from this catalog.")
                } else {
                    Text("""
                    The sources added from it are removed from your Library, with any that require them or were only \
                    added for them. Dungeons keep the creatures already added to them.
                    """)
                    .fixedSize(horizontal: false, vertical: true)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(removedIndexes) { sourceIndex in
                                HStack {
                                    Text(verbatim: sourceIndex.name)
                                        .bold()

                                    Spacer()

                                    if let originIndex = sourceIndex.originIndex {
                                        Text(verbatim: originIndex.name)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 7)

                                Divider()
                            }
                        }
                    }
                    .frame(maxHeight: 280)
                    .fixedSize(horizontal: false, vertical: true)
                }

                let suggestedIndexes = sourceIndexes.filter { suggestedSources.contains($0.identifier) }
                if !suggestedIndexes.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Suggested: Core Rulebooks")
                            .font(.caption)
                            .bold()
                            .foregroundStyle(.secondary)

                        ForEach(suggestedIndexes) { sourceIndex in
                            HStack {
                                Toggle(isOn: isAccepted(sourceIndex.identifier)) {
                                    Text(verbatim: sourceIndex.name)
                                        .bold()
                                }

                                Spacer()

                                if let originIndex = sourceIndex.originIndex {
                                    Text(verbatim: originIndex.name)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 7)

                            Divider()
                        }
                    }
                }
            case let .failure(error):
                GroupBox {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("This catalog can't be removed", systemImage: "exclamationmark.triangle.fill")
                            .font(.headline)
                            .foregroundStyle(.red)

                        Text(verbatim: error.localizedDescription)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(4)
                }
            case nil:
                ProgressView()
                    .controlSize(.small)
            }

            HStack {
                Spacer()

                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(role: .destructive) {
                    remove()
                } label: {
                    if let removedCount, removedCount > 0 {
                        Text("Remove Catalog and ^[\(removedCount) Source](inflect: true)")
                    } else {
                        Text("Remove Catalog")
                    }
                }
                .disabled(removedCount == nil)
            }
        }
        .padding(20)
        .frame(width: 520)
        .task {
            await findRemovedSources()
        }
    }

    /// Number of sources that are removed with the catalog, or `nil` when they aren't known.
    private var removedCount: Int? {
        if case let .success(identifiers) = result { identifiers.count + acceptedSources.count } else { nil }
    }

    /// Returns whether a suggested source is ticked, to remove it with the catalog.
    /// - Parameter identifier: Identifier of the source that is suggested.
    /// - Returns: Binding that ticks and unticks it.
    private func isAccepted(_ identifier: String) -> Binding<Bool> {
        Binding(
            get: { acceptedSources.contains(identifier) },
            set: { isAccepted in
                if isAccepted {
                    acceptedSources.insert(identifier)
                } else {
                    acceptedSources.remove(identifier)
                }
            },
        )
    }

    /// Removes the catalog from the store with its sources and the suggested sources that are ticked, and dismisses
    /// the sheet.
    private func remove() {
        // A batch that is importing from the catalog would fail without it, so it is stopped first.
        if let origin {
            for batch in importProgress.batches where batch.origin.isSamePlace(as: origin) {
                importProgress.cancel(batch)
            }
        }

        Task {
            do {
                let librarian = await Librarian.detached(modelContainer: modelContext.container)
                try await librarian.removeOrigin(originID, artworkIn: Curator())
                try await librarian.remove(acceptedSources, artworkIn: Curator())
                dismiss()
            } catch {
                result = .failure(error)
            }
        }
    }

    /// Finds the sources in the Library that are removed with the catalog, and the core rulebooks that leaves unused.
    private func findRemovedSources() async {
        do {
            let librarian = await Librarian.detached(modelContainer: modelContext.container)
            let removedSources = try await librarian.sourcesRemoved(withOrigin: originID)
            suggestedSources = try await librarian.unusedCoreRulebooks(without: removedSources)
            result = .success(removedSources)
        } catch {
            result = .failure(error)
        }
    }
}

#Preview {
    if let modelContainer = try? ModelContainer(
        for: OriginIndex.self,
        SourceIndex.self,
        EntityIndex.self,
        MapIndex.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true),
    ), let originIndex = try? OriginIndex(.folder(URL(filePath: "/Users/Shared/5etools"))) {
        // The sheet finds the catalog in the store by its identifier, which it only has once it is saved.
        let _ = modelContainer.mainContext.insert(originIndex)
        let _ = try? modelContainer.mainContext.save()

        RemoveCatalogSheet(originIndex: originIndex)
            .environment(ImportProgress())
            .modelContainer(modelContainer)
    }
}
