//
//  CatalogView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/26.
//

import FifthEdition
import Foundation
import ImageIO
import SwiftData
import SwiftUI

/// Sources that a catalog offers, as covers under the headings of their sections.
struct CatalogView: View {
    /// Batches that are importing sources.
    @Environment(ImportProgress.self) private var importProgress

    /// Model context of the store that the sources are updated in.
    @Environment(\.modelContext) private var modelContext

    /// Columns of covers, as many as fit the width of the view.
    private static let columns = [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 20, alignment: .top)]

    /// Longest side of a cover image as it is kept, in pixels, which is enough for the widest column at 2x.
    private static let coverPixelSize = 400

    /// Progress shown across the cover of a source while its update is prepared, before its batch begins.
    private static let preparingProgress = ProgressManager(totalCount: nil)

    /// Category of the sources shown, or `nil` to show those of every category.
    @AppStorage("CatalogView.category") private var category: Source.Category?

    /// Edition of the sources shown, or `nil` to show those of every edition and of none.
    @AppStorage("CatalogView.edition") private var edition: Edition?

    /// Catalog to display.
    private let catalog: Catalog

    /// Loader of the cover images of the catalog.
    private let loader: ContentLoader

    /// Origin that the catalog can be updated to, such as a later release, or `nil` when it has none.
    private let update: Origin?

    /// Source that the user is asked to confirm adding, or `nil` when none is.
    @State private var addingSource: Source?

    /// Cover images that have been fetched, by source identifier.
    @State private var covers: [String: Image] = [:]

    /// Whether the Option key is held, which shows a source that has an update as added, to remove it.
    @State private var isOptionPressed = false

    /// Source that the user is asked to confirm removing, or `nil` when none is.
    @State private var removingSource: Source?

    /// Text that the names of the sources shown contain, or empty to show them all.
    @State private var searchText = ""

    /// Sources that have been imported, from any catalog.
    @Query(SourceIndex.fetchDescriptorForImported()) private var sourceIndexes: [SourceIndex]

    /// Error that stopped an update before its batch began, or `nil` when none has.
    @State private var updateError: (any Error)?

    /// Tasks preparing the updates of sources, by source identifier, each until its batch begins.
    @State private var updateTasks: [String: Task<Void, Never>] = [:]

    /// Initialize a catalog view.
    /// - Parameters:
    ///   - catalog: Catalog to display.
    ///   - update: Origin that the catalog can be updated to, such as a later release, or `nil` when it has none.
    init(catalog: Catalog, update: Origin?) {
        self.catalog = catalog
        self.update = update
        loader = ContentLoader(origin: catalog.origin)
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Self.columns, alignment: .leading, spacing: 20) {
                ForEach(Source.Section.allCases, id: \.self) { section in
                    let sources = catalog.sources(in: section).filter(isShown)
                    if !sources.isEmpty {
                        Section {
                            ForEach(sources, id: \.identifier) { source in
                                SourceCover(
                                    source: source,
                                    cover: covers[source.identifier],
                                    status: status(of: source, hidingUpdates: isOptionPressed),
                                    add: { addingSource = source },
                                    remove: { removingSource = source },
                                    update: { update([source.identifier]) },
                                    stop: { stop(source) },
                                )
                                .task {
                                    await fetchCover(of: source)
                                }
                            }
                        } header: {
                            Text(section.name())
                                .font(.title2)
                                .bold()
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .padding()
        }
        .overlay {
            if !catalog.sources.contains(where: isShown) {
                if searchText.isEmpty {
                    ContentUnavailableView("No sources match the filter", systemImage: "line.3.horizontal.decrease")
                } else {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            let updatableSources = updatableSources
            if !updatableSources.isEmpty {
                UpdateBar(count: updatableSources.count) {
                    update(updatableSources)
                }
            }
        }
        .searchable(text: $searchText)
        .onModifierKeysChanged(mask: .option) { _, modifiers in
            isOptionPressed = modifiers.contains(.option)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Category", selection: $category) {
                    Text("All")
                        .tag(Source.Category?.none)
                    ForEach(Source.Category.allCases, id: \.self) { category in
                        Text(category.name())
                            .tag(Source.Category?.some(category))
                    }
                }
                .pickerStyle(.segmented)
            }

            ToolbarItem {
                Menu("Filter", systemImage: "line.3.horizontal.decrease") {
                    Picker("Edition", selection: $edition) {
                        Text("All")
                            .tag(Edition?.none)
                        Text(Edition.modern.name())
                            .tag(Edition?.some(.modern))
                        Text(Edition.legacy.name())
                            .tag(Edition?.some(.legacy))
                    }
                    .pickerStyle(.inline)
                }
                .menuIndicator(.hidden)
            }
        }
        .sheet(item: $addingSource) { source in
            AddSourceSheet(source: source, cover: covers[source.identifier], catalog: catalog)
        }
        .sheet(item: $removingSource) { source in
            RemoveSourceSheet(source: source)
        }
        .alert(
            "The update couldn't begin",
            isPresented: Binding(get: { updateError != nil }, set: { _ in updateError = nil }),
            presenting: updateError,
        ) { _ in
        } message: { error in
            Text(verbatim: error.localizedDescription)
        }
    }

    /// Identifiers of the sources that the catalog has an update of, and that aren't being updated.
    private var updatableSources: Set<String> {
        Set(
            catalog.sources
                .filter { if case .updatable = status(of: $0, hidingUpdates: false) { true } else { false } }
                .map(\.identifier),
        )
    }

    /// Returns whether the filter and the search show a source.
    /// - Parameter source: Source of the catalog.
    /// - Returns: `true` when the sources of its category and edition are shown, and its name contains the text
    ///   searched for.
    private func isShown(_ source: Source) -> Bool {
        if !searchText.isEmpty, !source.name.localizedStandardContains(searchText) { return false }
        if let category, source.category != category { return false }
        if let edition, source.edition != edition { return false }

        return true
    }

    /// Returns whether a source has been added, or is being, and whether the catalog has an update of it.
    ///
    /// While the Option key is held, a source that has an update is shown as added, so that it can be removed.
    /// - Parameters:
    ///   - source: Source of the catalog.
    ///   - hidingUpdates: Whether a source that has an update is shown as added.
    /// - Returns: Status that its cover shows.
    private func status(of source: Source, hidingUpdates: Bool) -> SourceCover.Status {
        if let batch = importProgress.batch(importing: source.identifier, from: catalog.origin) {
            .importing(batch.progress)
        } else if updateTasks[source.identifier] != nil {
            .importing(Self.preparingProgress)
        } else if let sourceIndex = sourceIndexes.first(where: { $0.identifier == source.identifier }) {
            if hidingUpdates || !sourceIndex.hasUpdate(in: catalog, update: update) {
                .added
            } else {
                .updatable
            }
        } else {
            .available
        }
    }

    /// Begins the batch that updates sources, once what they require has been read.
    ///
    /// A catalog that can be updated to another origin, such as a later release, is moved to it first, and the
    /// sources are read from there.
    /// - Parameter identifiers: Identifiers of the sources to update.
    private func update(_ identifiers: Set<String>) {
        let task = Task {
            do {
                let librarian = await Librarian.detached(modelContainer: modelContext.container)
                let origin = update ?? catalog.origin
                let (importer, manifest) = try await origin.accessing { () -> (Importer, Manifest) in
                    let manager = ProgressManager(totalCount: 2)
                    var catalog = catalog
                    if update != nil {
                        catalog = try await ContentLoader(origin: origin)
                            .catalog(progress: manager.subprogress(assigningCount: 1))
                    }

                    // A source that the catalog no longer lists has nothing to be updated from.
                    let sources = identifiers.filter { identifier in
                        catalog.sources.contains { $0.identifier == identifier }
                    }
                    let importer = Importer(catalog: catalog, librarian: librarian)
                    var manifest = try await importer.manifest(
                        for: sources,
                        progress: manager.subprogress(assigningCount: 1),
                    )
                    manifest.isUpdate = true
                    return (importer, manifest)
                }

                try Task.checkCancellation()
                try await librarian.updateOrigin(catalog.origin)
                importProgress.run(manifest, with: importer)
            } catch {
                // An update that was stopped may end with the error of whatever it was doing at the time.
                if !Task.isCancelled {
                    updateError = error
                }
            }

            for identifier in identifiers {
                updateTasks[identifier] = nil
            }
        }

        for identifier in identifiers {
            updateTasks[identifier] = task
        }
    }

    /// Stops the batch that is adding or updating a source, or the update of it that is being prepared.
    /// - Parameter source: Source being added or updated.
    private func stop(_ source: Source) {
        if let batch = importProgress.batch(importing: source.identifier, from: catalog.origin) {
            importProgress.cancel(batch)
        } else if let updateTask = updateTasks[source.identifier] {
            updateTask.cancel()
        }
    }

    /// Fetches the cover image of a source, once its cover comes into view.
    /// - Parameter source: Source whose cover is shown.
    private func fetchCover(of source: Source) async {
        guard covers[source.identifier] == nil, let href = source.cover else { return }

        let image = await Self.image(for: href, with: loader, longestSide: Self.coverPixelSize)
        if let image {
            covers[source.identifier] = Image(decorative: image, scale: 1)
        }
    }

    /// Fetches an image of an origin and reads it at a reduced size, away from the main actor.
    ///
    /// The image is read while the app has the access the user gave to the folder of the origin, so that nothing
    /// needs that access to draw it later.
    /// - Parameters:
    ///   - href: Image to fetch.
    ///   - loader: Loader of the origin that has the image.
    ///   - longestSide: Longest side of the image that is returned, in pixels.
    /// - Returns: Image, or `nil` if it can't be fetched or read.
    private nonisolated static func image(
        for href: MediaHref,
        with loader: ContentLoader,
        longestSide: Int,
    ) async -> CGImage? {
        try? await loader.origin.accessing { () -> CGImage? in
            let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
            let fileURL = try await loader.imageFile(for: href, progress: progress)

            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: longestSide,
            ]
            guard let imageSource = CGImageSourceCreateWithURL(fileURL as CFURL, nil) else { return nil }
            return CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary)
        }
    }
}

#Preview {
    CatalogView(catalog: Catalog.preview, update: nil)
        .environment(ImportProgress())
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
        .frame(width: 720, height: 480)
}
