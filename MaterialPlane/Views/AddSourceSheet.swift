//
//  AddSourceSheet.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/26.
//

import FifthEdition
import Foundation
import SwiftData
import SwiftUI

/// Sheet that confirms adding a source to the Library, listing the sources it can't be added without.
///
/// What the source requires is read from its files as soon as the sheet is shown, so that the batch it begins has
/// everything the source copies from. The sheet also suggests the core rulebooks of the edition of the source that
/// the Library lacks, which are added with it unless they are unticked, and lists the sources already in the
/// Library that are imported again with it.
struct AddSourceSheet: View {
    /// Action that dismisses the sheet.
    @Environment(\.dismiss) private var dismiss

    /// Batches that are importing sources.
    @Environment(ImportProgress.self) private var importProgress

    /// Model context of the store that sources are imported into.
    @Environment(\.modelContext) private var modelContext

    /// Shape of a cover, as its width over its height.
    private static let coverAspectRatio = 3.0 / 4.0

    /// Height of the cover beside the title.
    private static let coverHeight = 64.0

    /// Catalog that offers the source.
    private let catalog: Catalog

    /// Cover image, or `nil` to show the identifier of the source in its place.
    private let cover: Image?

    /// Source to add.
    private let source: Source

    /// Sources that the batch would read for the manifest, `nil` until they have been found.
    @State private var batch: Manifest?

    /// Suggested sources that the user unticked, by source identifier.
    @State private var declinedSources: Set<String> = []

    /// Importer of the catalog, once it has been made.
    @State private var importer: Importer?

    /// Manifest of the source and those suggested with it, or the error reading what they require, `nil` until
    /// either is known.
    @State private var result: Result<Manifest, any Error>?

    /// Sources that have been imported, from any catalog.
    @Query(SourceIndex.fetchDescriptorForImported()) private var sourceIndexes: [SourceIndex]

    /// Initialize a sheet that adds a source.
    /// - Parameters:
    ///   - source: Source to add.
    ///   - cover: Cover image, or `nil` to show the identifier of the source in its place.
    ///   - catalog: Catalog that offers the source.
    init(source: Source, cover: Image?, catalog: Catalog) {
        self.catalog = catalog
        self.cover = cover
        self.source = source
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Color.clear
                    .aspectRatio(Self.coverAspectRatio, contentMode: .fit)
                    .frame(height: Self.coverHeight)
                    .overlay {
                        if let cover {
                            cover
                                .resizable()
                                .scaledToFill()
                        } else {
                            Text(verbatim: source.identifier)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .background(.quaternary)
                    .clipShape(.rect(cornerRadius: 4))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Add \(source.name)?")
                        .font(.title2)
                        .bold()

                    Text(verbatim: source.summary())
                        .foregroundStyle(.secondary)
                }
            }

            switch result {
            case .success:
                if let manifest {
                    let requiredSources = manifest.requiredSources.sorted()
                    if !requiredSources.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            heading("Required")

                            ForEach(requiredSources, id: \.self) { identifier in
                                requirement(identifier)
                                Divider()
                            }
                        }
                    }
                }

                if !suggestedSources.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        heading("Suggested: Core Rulebooks")

                        ForEach(suggestedSources) { source in
                            suggestion(source)
                            Divider()
                        }
                    }
                }

                if let manifest, let batch {
                    let identifiers = againSources(of: batch, for: manifest)
                    if !identifiers.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            heading("Imported Again")

                            ForEach(identifiers, id: \.self) { identifier in
                                again(identifier, in: batch, for: manifest)
                                Divider()
                            }
                        }
                    }
                }
            case let .failure(error):
                GroupBox {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("This source can't be added", systemImage: "exclamationmark.triangle.fill")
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

                Button {
                    add()
                } label: {
                    if newSourceCount > 1 {
                        Text("Add ^[\(newSourceCount) Source](inflect: true)")
                    } else {
                        Text("Add")
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canAdd)
            }
        }
        .padding(20)
        .frame(width: 520)
        .task {
            await read()
        }
        .task(id: manifest) {
            await findBatch()
        }
    }

    /// Returns the heading of a list of sources.
    /// - Parameter title: Title of the list.
    /// - Returns: Title in the style of a heading.
    private func heading(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.caption)
            .bold()
            .foregroundStyle(.secondary)
    }

    /// Returns the row of a source that is required.
    /// - Parameter identifier: Source identifier.
    /// - Returns: Name of the source, with whether it is already added or what it holds.
    private func requirement(_ identifier: String) -> some View {
        HStack {
            let source = catalog.sources.first { $0.identifier == identifier }
            Text(verbatim: source?.name ?? identifier)
                .bold()

            Spacer()

            if isAdded(identifier) {
                Text("Already added")
                    .foregroundStyle(.secondary)
            } else if let source {
                Text(verbatim: source.summary())
                    .foregroundStyle(.secondary)
            } else {
                Text("Not in this catalog")
                    .foregroundStyle(.red)
            }
        }
        .padding(.vertical, 7)
    }

    /// Returns whether a source has been imported, from any catalog.
    /// - Parameter identifier: Source identifier.
    /// - Returns: `true` if the Library has the source.
    private func isAdded(_ identifier: String) -> Bool {
        sourceIndexes.contains { $0.identifier == identifier }
    }

    /// Manifest that adds the source with the suggested sources that are ticked, or `nil` when what they require
    /// hasn't been read.
    private var manifest: Manifest? {
        guard case var .success(manifest) = result else { return nil }

        let suggestedSources = Set(suggestedSources.map(\.identifier)).subtracting(declinedSources)
        manifest.sources = suggestedSources.union([source.identifier])
        return manifest
    }

    /// Core rulebooks of the edition of the source that the Library lacks, in the order the catalog offers them.
    ///
    /// The source itself isn't suggested, and nor is one it requires, which is added anyway.
    private var suggestedSources: [Source] {
        guard case var .success(manifest) = result, let edition = source.edition else { return [] }

        manifest.sources = [source.identifier]
        return catalog.sources(in: .coreRulebooks).filter {
            $0.edition == edition && !manifest.allSources.contains($0.identifier) && !isAdded($0.identifier)
        }
    }

    /// Returns the row of a source that is suggested, with the checkbox that adds it.
    /// - Parameter source: Source that is suggested.
    /// - Returns: Checkbox with the name of the source, and what it holds.
    private func suggestion(_ source: Source) -> some View {
        HStack {
            Toggle(isOn: isSuggested(source)) {
                Text(verbatim: source.name)
                    .bold()
            }

            Spacer()

            Text(verbatim: source.summary())
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 7)
    }

    /// Returns the sources of a manifest that the Library lacks and the catalog doesn't offer.
    /// - Parameter manifest: Manifest that adds the source.
    /// - Returns: Identifiers of the sources that can't be had.
    private func missingSources(of manifest: Manifest) -> Set<String> {
        newSources(of: manifest).filter { identifier in !catalog.sources.contains { $0.identifier == identifier } }
    }

    /// Returns the sources of a manifest that the Library lacks.
    /// - Parameter manifest: Manifest that adds the source.
    /// - Returns: Identifiers of the source that was chosen, and of those it requires that haven't been imported.
    private func newSources(of manifest: Manifest) -> Set<String> {
        manifest.sources.union(manifest.requiredSources.filter { !isAdded($0) })
    }

    /// Returns the sources already in the Library that a batch reads again.
    /// - Parameters:
    ///   - batch: Sources that the batch would read.
    ///   - manifest: Manifest that adds the source.
    /// - Returns: Identifiers of the sources, other than those chosen, in order.
    private func againSources(of batch: Manifest, for manifest: Manifest) -> [String] {
        batch.sources.subtracting(manifest.sources).filter(isAdded).sorted()
    }

    /// Returns the row of a source that is imported again.
    /// - Parameters:
    ///   - identifier: Source identifier.
    ///   - batch: Sources that the batch would read.
    ///   - manifest: Manifest that adds the source.
    /// - Returns: Name of the source, with why it is imported again.
    private func again(_ identifier: String, in batch: Manifest, for manifest: Manifest) -> some View {
        HStack {
            Text(verbatim: name(of: identifier))
                .bold()

            Spacer()

            // A source is read again because it requires a source being read. Any other has a newer version in
            // the catalog: one that is required, or one that makes magic items from the mundane items of a source.
            let requirements = batch.requirements[identifier, default: []].intersection(batch.sources)
            if !manifest.requiredSources.contains(identifier), !requirements.isEmpty {
                Text("Requires \(requirements.map(name(of:)).sorted().formatted(.list(type: .and)))")
                    .foregroundStyle(.secondary)
            } else {
                Text("Has an update")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 7)
    }

    /// Returns the name of a source, as the catalog lists it.
    /// - Parameter identifier: Source identifier.
    /// - Returns: Name of the source, or its identifier when the catalog doesn't offer it.
    private func name(of identifier: String) -> String {
        if let source = catalog.sources.first(where: { $0.identifier == identifier }) {
            source.name
        } else {
            identifier
        }
    }

    /// Returns whether a suggested source is ticked, to add it with the source.
    /// - Parameter source: Source that is suggested.
    /// - Returns: Binding that is `true` unless the user unticked the source.
    private func isSuggested(_ source: Source) -> Binding<Bool> {
        Binding(
            get: { !declinedSources.contains(source.identifier) },
            set: { isSuggested in
                if isSuggested {
                    declinedSources.remove(source.identifier)
                } else {
                    declinedSources.insert(source.identifier)
                }
            },
        )
    }

    /// Number of sources that adding the source adds to the Library, or none until what it requires has been read.
    private var newSourceCount: Int {
        if let manifest { newSources(of: manifest).count } else { 0 }
    }

    /// Whether the source can be added: what it requires has been read, and all of it can be had.
    private var canAdd: Bool {
        if let manifest { missingSources(of: manifest).isEmpty } else { false }
    }

    /// Begins the batch that adds the source, and dismisses the sheet.
    private func add() {
        guard let importer, let manifest else { return }

        importProgress.run(manifest, with: importer)
        dismiss()
    }

    /// Finds the sources that the batch would read, each time the sources to add change.
    private func findBatch() async {
        batch = nil
        guard let importer, let manifest else { return }

        // A search that fails leaves the list out: adding the source then fails for the same reason, and says so.
        batch = try? await catalog.origin.accessing {
            let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
            return try await importer.batchManifest(for: manifest, progress: progress)
        }
    }

    /// Reads what the source requires, and what the core rulebooks of its edition do, with the access the user gave
    /// to the folder of the catalog.
    private func read() async {
        do {
            let librarian = await Librarian.detached(modelContainer: modelContext.container)
            let importer = Importer(catalog: catalog, librarian: librarian)
            let coreRulebooks = catalog.sources(in: .coreRulebooks).filter { $0.edition == source.edition }
            let sources = Set(coreRulebooks.map(\.identifier)).union([source.identifier])
            let manifest = try await catalog.origin.accessing {
                let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
                return try await importer.manifest(for: sources, progress: progress)
            }

            self.importer = importer
            result = .success(manifest)
        } catch {
            result = .failure(error)
        }
    }
}

#Preview {
    // The preview content's own source requires the Monster Manual; the other core rulebooks of its edition are
    // suggested, but not those of the other edition.
    if let source = Catalog.preview.sources.first(where: { $0.identifier == "$MP" }),
       let cover = NSImage(contentsOf: .previewContent.appending(path: "img/covers/$MP.webp"))
    {
        AddSourceSheet(source: source, cover: Image(nsImage: cover), catalog: .preview)
            .environment(ImportProgress())
            .modelContainer(
                for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
                inMemory: true,
            )
    }
}

#Preview("Failed") {
    // A site that isn't running can't say what the source requires, so the sheet shows the error.
    if let url = URL(string: "http://127.0.0.1:9") {
        let source = Source(
            name: "Volo's Guide to Monsters",
            identifier: "VGM",
            kind: .book(.supplement),
            counts: [.creature: 141, .species: 13],
        )

        AddSourceSheet(source: source, cover: nil, catalog: Catalog(origin: .site(url), sources: [source]))
            .environment(ImportProgress())
            .modelContainer(
                for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
                inMemory: true,
            )
    }
}
