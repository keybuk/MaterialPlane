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

    /// Columns of covers, as many as fit the width of the view.
    private static let columns = [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 20, alignment: .top)]

    /// Longest side of a cover image as it is kept, in pixels, which is enough for the widest column at 2x.
    private static let coverPixelSize = 400

    /// Category of the sources shown, or `nil` to show those of every category.
    @AppStorage("CatalogView.category") private var category: Source.Category?

    /// Edition of the sources shown, or `nil` to show those of every edition and of none.
    @AppStorage("CatalogView.edition") private var edition: Edition?

    /// Catalog to display.
    private let catalog: Catalog

    /// Loader of the cover images of the catalog.
    private let loader: ContentLoader

    /// Source that the user is asked to confirm adding, or `nil` when none is.
    @State private var addingSource: Source?

    /// Cover images that have been fetched, by source identifier.
    @State private var covers: [String: Image] = [:]

    /// Source that the user is asked to confirm removing, or `nil` when none is.
    @State private var removingSource: Source?

    /// Text that the names of the sources shown contain, or empty to show them all.
    @State private var searchText = ""

    /// Sources that have been imported, from any catalog.
    @Query(SourceIndex.fetchDescriptorForImported()) private var sourceIndexes: [SourceIndex]

    /// Initialize a catalog view.
    /// - Parameter catalog: Catalog to display.
    init(catalog: Catalog) {
        self.catalog = catalog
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
                                    status: status(of: source),
                                    add: { addingSource = source },
                                    remove: { removingSource = source },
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
        .searchable(text: $searchText)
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

    /// Returns whether a source has been added, or is being.
    /// - Parameter source: Source of the catalog.
    /// - Returns: Status that its cover shows.
    private func status(of source: Source) -> SourceCover.Status {
        if let batch = importProgress.batch(importing: source.identifier, from: catalog.origin) {
            .importing(batch.progress)
        } else if sourceIndexes.contains(where: { $0.identifier == source.identifier }) {
            .added
        } else {
            .available
        }
    }

    /// Stops the batch that is adding a source.
    /// - Parameter source: Source being added.
    private func stop(_ source: Source) {
        if let batch = importProgress.batch(importing: source.identifier, from: catalog.origin) {
            importProgress.cancel(batch)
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
    CatalogView(catalog: Catalog.preview)
        .environment(ImportProgress())
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
        .frame(width: 720, height: 480)
}
