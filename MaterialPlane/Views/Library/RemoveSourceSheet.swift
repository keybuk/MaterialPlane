//
//  RemoveSourceSheet.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/31/26.
//

import FifthEdition
import Foundation
import SwiftData
import SwiftUI

/// Sheet that confirms removing one or more sources from the Library, listing the sources that are removed with them.
///
/// The sources in the Library that go with the sources are found as soon as the sheet is shown: those that require
/// them, and those that were added only because they require them. The sheet also suggests the core rulebooks that
/// no other source of their edition is left to use, each with a checkbox to remove it as well.
struct RemoveSourceSheet: View {
    /// Action that dismisses the sheet.
    @Environment(\.dismiss) private var dismiss

    /// Model context of the store that the source is removed from.
    @Environment(\.modelContext) private var modelContext

    /// Sources to remove.
    private let sources: [Source]

    /// Suggested sources that the user ticked, by source identifier.
    @State private var acceptedSources: Set<String> = []

    /// Identifiers of the sources that are removed with the sources, or the error finding or removing them, `nil`
    /// until either is known.
    @State private var result: Result<Set<String>, any Error>?

    /// Sources that have been imported, from any catalog.
    @Query(SourceIndex.fetchDescriptorForImported()) private var sourceIndexes: [SourceIndex]

    /// Identifiers of the core rulebooks that removing the sources leaves unused, which are suggested.
    @State private var suggestedSources: Set<String> = []

    /// Initialize a sheet that removes sources.
    /// - Parameter sources: Sources to remove.
    init(sources: [Source]) {
        self.sources = sources
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if sources.count == 1, let source = sources.first {
                Text("Remove \(source.name)?")
                    .font(.title2)
                    .bold()
            } else {
                Text("Remove ^[\(sources.count) Source](inflect: true)?")
                    .font(.title2)
                    .bold()

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(sources) { source in
                        Text(verbatim: source.name)
                            .bold()
                            .padding(.vertical, 7)

                        Divider()
                    }
                }
            }

            switch result {
            case let .success(identifiers):
                let removedIndexes = sourceIndexes.filter { identifiers.contains($0.identifier) }
                if removedIndexes.isEmpty {
                    Group {
                        if sources.count == 1 {
                            Text("""
                            Its content is removed from your Library. Dungeons keep the creatures already added to \
                            them.
                            """)
                        } else {
                            Text("""
                            Their content is removed from your Library. Dungeons keep the creatures already added to \
                            them.
                            """)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    Group {
                        if sources.count == 1 {
                            Text("""
                            Sources that require it, and sources that were only added for it, are removed from your \
                            Library too:
                            """)
                        } else {
                            Text("""
                            Sources that require them, and sources that were only added for them, are removed from \
                            your Library too:
                            """)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)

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
                        Group {
                            if sources.count == 1 {
                                Label("This source can't be removed", systemImage: "exclamationmark.triangle.fill")
                            } else {
                                Label("These sources can't be removed", systemImage: "exclamationmark.triangle.fill")
                            }
                        }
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
                    if let removedCount, removedCount + sources.count > 1 {
                        Text("Remove ^[\(removedCount + sources.count) Source](inflect: true)")
                    } else {
                        Text("Remove")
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

    /// Number of sources that are removed with the sources, or `nil` when they aren't known.
    private var removedCount: Int? {
        if case let .success(identifiers) = result { identifiers.count + acceptedSources.count } else { nil }
    }

    /// Returns whether a suggested source is ticked, to remove it with the sources.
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

    /// Removes the sources from the store with the sources that go with them and the suggested sources that are
    /// ticked, and dismisses the sheet.
    private func remove() {
        Task {
            do {
                let librarian = await Librarian.detached(modelContainer: modelContext.container)
                try await librarian.remove(acceptedSources.union(sources.map(\.identifier)), artworkIn: Curator())
                dismiss()
            } catch {
                result = .failure(error)
            }
        }
    }

    /// Finds the sources in the Library that are removed with the sources, and the core rulebooks that leaves unused.
    private func findRemovedSources() async {
        do {
            let librarian = await Librarian.detached(modelContainer: modelContext.container)
            let identifiers = Set(sources.map(\.identifier))
            let removedSources = try await librarian.sourcesRemoved(with: identifiers)
            suggestedSources = try await librarian.unusedCoreRulebooks(without: removedSources.union(identifiers))
            result = .success(removedSources)
        } catch {
            result = .failure(error)
        }
    }
}

#Preview {
    RemoveSourceSheet(sources: [Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core))])
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
}

#Preview("Several") {
    RemoveSourceSheet(sources: [
        Source(name: "Monster Manifest (2025)", identifier: "XMF", kind: .book(.core)),
        Source(name: "Curse of Strata", identifier: "CoSt", kind: .adventure(.supplement)),
    ])
    .modelContainer(
        for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
        inMemory: true,
    )
}
