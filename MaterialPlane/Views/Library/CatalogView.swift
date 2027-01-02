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
    private static let columns = [
        GridItem(.adaptive(minimum: coverMinimumWidth, maximum: 200), spacing: coverSpacing, alignment: .top),
    ]

    /// Narrowest that a cover is drawn.
    private static let coverMinimumWidth = 150.0

    /// Longest side of a cover image as it is kept, in pixels, which is enough for the widest column at 2x.
    private static let coverPixelSize = 400

    /// Space between covers.
    private static let coverSpacing = 20.0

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

    /// Opens a source that has been added, to show its content.
    private let open: (Source) -> Void

    /// Sources that the user is asked to confirm adding or removing, or `nil` when none are.
    @State private var confirmation: Confirmation?

    /// Number of columns of covers that fit the width of the view, which the arrow keys move between.
    @State private var columnCount = 1

    /// Cover images that have been fetched, by source identifier.
    @State private var covers: [String: Image] = [:]

    /// Whether the covers have the keyboard focus, so that the arrow keys move the selection.
    @FocusState private var isFocused: Bool

    /// Modifier keys that are held, of those that change what clicking a cover selects.
    @State private var modifiers: EventModifiers = []

    /// Text that the names of the sources shown contain, or empty to show them all.
    @State private var searchText = ""

    /// Identifiers of the sources whose covers are selected.
    @State private var selection: Set<String> = []

    /// Identifier of the source that a click or an arrow key with the Shift key held selects from, or `nil` when none
    /// is selected.
    @State private var selectionAnchor: String?

    /// Identifier of the source that was last selected, which the arrow keys move from, or `nil` when none is selected.
    @State private var selectionCursor: String?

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
    ///   - open: Opens a source that has been added, to show its content.
    init(catalog: Catalog, update: Origin?, open: @escaping (Source) -> Void) {
        self.catalog = catalog
        self.update = update
        self.open = open
        loader = ContentLoader(origin: catalog.origin)
    }

    var body: some View {
        ScrollViewReader { scrollView in
            ScrollView {
                LazyVGrid(columns: Self.columns, alignment: .leading, spacing: Self.coverSpacing) {
                    ForEach(Source.Section.allCases, id: \.self) { section in
                        let sources = catalog.sources(in: section).filter(isShown)
                        if !sources.isEmpty {
                            Section {
                                ForEach(sources, id: \.identifier) { source in
                                    SourceCover(
                                        source: source,
                                        cover: covers[source.identifier],
                                        status: status(of: source),
                                        isSelected: selection.contains(source.identifier),
                                        stop: { stop(source) },
                                    )
                                    .contentShape(.rect)
                                    .onTapGesture {
                                        select(source)
                                        isFocused = true
                                    }
                                    .simultaneousGesture(TapGesture(count: 2).onEnded {
                                        if isAdded(source) {
                                            open(source)
                                        }
                                    })
                                    .accessibilityAddTraits(
                                        selection.contains(source.identifier) ? [.isButton, .isSelected] : .isButton,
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
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { width in
                    columnCount = max(
                        1,
                        Int((width + Self.coverSpacing) / (Self.coverMinimumWidth + Self.coverSpacing)),
                    )
                }
                .padding()
                .background {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture {
                            selection = []
                            selectionAnchor = nil
                            selectionCursor = nil
                            isFocused = true
                        }
                }
            }
            .focusable()
            .focused($isFocused)
            .focusEffectDisabled()
            .onKeyPress(keys: [.downArrow, .leftArrow, .rightArrow, .upArrow]) { keyPress in
                move(keyPress.key, extendingSelection: keyPress.modifiers.contains(.shift))
                return .handled
            }
            .onKeyPress(.return) {
                let selectedSources = selectedSources
                guard selectedSources.count == 1, let source = selectedSources.first, isAdded(source) else {
                    return .ignored
                }

                open(source)
                return .handled
            }
            .onChange(of: selectionCursor) { _, identifier in
                if let identifier {
                    scrollView.scrollTo(identifier)
                }
            }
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
            let selectedSources = selectedSources
            let updatableSources = updatableSources
            if !selectedSources.isEmpty {
                let availableSources = selectedSources.filter { source in
                    if case .available = status(of: source) { true } else { false }
                }
                let addedSources = selectedSources.filter(isAdded)
                let selectedUpdates = updatableSources.intersection(selectedSources.map(\.identifier))
                SelectionBar(
                    count: selectedSources.count,
                    addCount: availableSources.count,
                    updateCount: selectedUpdates.count,
                    removeCount: addedSources.count,
                    canOpen: selectedSources.count == 1 && addedSources.count == 1,
                    add: { confirmation = .add(availableSources) },
                    update: { update(selectedUpdates) },
                    remove: { confirmation = .remove(addedSources) },
                    open: {
                        if let source = addedSources.first {
                            open(source)
                        }
                    },
                )
            } else if !updatableSources.isEmpty {
                UpdateBar(count: updatableSources.count) {
                    update(updatableSources)
                }
            }
        }
        .searchable(text: $searchText)
        .onModifierKeysChanged(mask: [.command, .shift]) { _, modifiers in
            self.modifiers = modifiers
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Edition", selection: $edition) {
                    Text("All")
                        .tag(Edition?.none)
                    Text(Edition.modern.name())
                        .tag(Edition?.some(.modern))
                    Text(Edition.legacy.name())
                        .tag(Edition?.some(.legacy))
                }
                .pickerStyle(.segmented)
            }

            ToolbarItem {
                Menu("Filter", systemImage: "line.3.horizontal.decrease") {
                    Picker("Category", selection: $category) {
                        Text("All")
                            .tag(Source.Category?.none)
                        ForEach(Source.Category.allCases, id: \.self) { category in
                            Text(category.name())
                                .tag(Source.Category?.some(category))
                        }
                    }
                    .pickerStyle(.inline)
                }
                .menuIndicator(.hidden)
            }
        }
        .sheet(item: $confirmation) { confirmation in
            switch confirmation {
            case let .add(sources):
                AddSourceSheet(sources: sources, covers: covers, catalog: catalog)
            case let .remove(sources):
                RemoveSourceSheet(sources: sources)
            }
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

    /// Sources that are shown whose covers are selected, in the order of the catalog.
    private var selectedSources: [Source] {
        catalog.sources.filter { selection.contains($0.identifier) && isShown($0) }
    }

    /// Identifiers of the sources that the catalog has an update of, and that aren't being updated.
    private var updatableSources: Set<String> {
        Set(
            catalog.sources
                .filter { if case .updatable = status(of: $0) { true } else { false } }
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
    /// - Parameter source: Source of the catalog.
    /// - Returns: Status that its cover shows.
    private func status(of source: Source) -> SourceCover.Status {
        if let batch = importProgress.batch(importing: source.identifier, from: catalog.origin) {
            .importing(batch.progress)
        } else if updateTasks[source.identifier] != nil {
            .importing(Self.preparingProgress)
        } else if let sourceIndex = sourceIndexes.first(where: { $0.identifier == source.identifier }) {
            if sourceIndex.hasUpdate(in: catalog, update: update) { .updatable } else { .added }
        } else {
            .available
        }
    }

    /// Returns whether a source has been added, and isn't being updated.
    /// - Parameter source: Source of the catalog.
    /// - Returns: `true` when the source can be opened and removed.
    private func isAdded(_ source: Source) -> Bool {
        switch status(of: source) {
        case .added, .updatable: true
        case .available, .importing: false
        }
    }

    /// Selects the cover of a source that is clicked.
    ///
    /// A click selects that cover alone. With the Command key held it adds the cover to those selected, or takes it
    /// away, and with the Shift key held it selects every cover from the one last clicked to this one.
    /// - Parameter source: Source whose cover is clicked.
    private func select(_ source: Source) {
        let identifiers = Source.Section.allCases.flatMap { section in
            catalog.sources(in: section).filter(isShown).map(\.identifier)
        }

        if modifiers.contains(.command) {
            selection.formSymmetricDifference([source.identifier])
            selectionAnchor = source.identifier
            selectionCursor = source.identifier
        } else {
            select(source.identifier, of: identifiers, extendingSelection: modifiers.contains(.shift))
        }
    }

    /// Selects the cover beside the one last selected, when an arrow key is pressed.
    ///
    /// The Up and Down keys select the cover in the row above or below, in the same column or the last of a shorter
    /// row, and the Left and Right keys the cover before or after, into the next row at the end of one. With none
    /// selected, any of them selects the first cover. With the Shift key held, every cover from the one that was
    /// clicked to the one the key moves to is selected, with those that were selected before it.
    /// - Parameters:
    ///   - key: Arrow key that is pressed.
    ///   - extendingSelection: Whether the Shift key is held.
    private func move(_ key: KeyEquivalent, extendingSelection: Bool) {
        // Each section begins a row of its own.
        let rows = Source.Section.allCases.flatMap { section in
            let identifiers = catalog.sources(in: section).filter(isShown).map(\.identifier)
            return stride(from: 0, to: identifiers.count, by: columnCount).map { index in
                Array(identifiers[index..<min(index + columnCount, identifiers.count)])
            }
        }
        let identifiers = rows.flatMap(\.self)

        let identifier: String? = if let selectionCursor,
                                     let index = identifiers.firstIndex(of: selectionCursor),
                                     let row = rows.firstIndex(where: { $0.contains(selectionCursor) }),
                                     let column = rows[row].firstIndex(of: selectionCursor)
        {
            switch key {
            case .downArrow: row + 1 < rows.count ? rows[row + 1][min(column, rows[row + 1].count - 1)] : nil
            case .leftArrow: index > 0 ? identifiers[index - 1] : nil
            case .rightArrow: index + 1 < identifiers.count ? identifiers[index + 1] : nil
            case .upArrow: row > 0 ? rows[row - 1][min(column, rows[row - 1].count - 1)] : nil
            default: nil
            }
        } else {
            identifiers.first
        }
        if let identifier {
            select(identifier, of: identifiers, extendingSelection: extendingSelection)
        }
    }

    /// Selects a cover alone, or every cover from the anchor to it.
    ///
    /// The covers between the anchor and the cover last selected are given back first, so that a range shrinks as
    /// well as grows, and the covers that were selected before the anchor was stay selected.
    /// - Parameters:
    ///   - identifier: Identifier of the source whose cover is selected.
    ///   - identifiers: Identifiers of the sources whose covers are shown, in their order.
    ///   - extendingSelection: Whether every cover from the anchor is selected, when there is one.
    private func select(_ identifier: String, of identifiers: [String], extendingSelection: Bool) {
        if extendingSelection,
           let selectionAnchor,
           let anchorIndex = identifiers.firstIndex(of: selectionAnchor),
           let index = identifiers.firstIndex(of: identifier)
        {
            if let selectionCursor, let cursorIndex = identifiers.firstIndex(of: selectionCursor) {
                selection.subtract(identifiers[min(anchorIndex, cursorIndex)...max(anchorIndex, cursorIndex)])
            }
            selection.formUnion(identifiers[min(anchorIndex, index)...max(anchorIndex, index)])
        } else {
            selection = [identifier]
            selectionAnchor = identifier
        }
        selectionCursor = identifier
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

extension CatalogView {
    /// Sources that the user is asked to confirm adding or removing.
    enum Confirmation: Hashable {
        /// The user is asked to confirm adding sources.
        /// - Parameter sources: Sources to add.
        case add([Source])

        /// The user is asked to confirm removing sources.
        /// - Parameter sources: Sources to remove.
        case remove([Source])
    }
}

extension CatalogView.Confirmation: Identifiable {
    var id: Self { self }
}

#Preview {
    CatalogView(catalog: Catalog.preview, update: nil) { _ in }
        .environment(ImportProgress())
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
        .frame(width: 720, height: 480)
}
