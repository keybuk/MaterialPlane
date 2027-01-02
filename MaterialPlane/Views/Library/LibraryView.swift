//
//  LibraryView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import FifthEdition
import Foundation
import SwiftData
import SwiftUI

/// View of the Library: the catalogs that the user has added, the sources they offer, and those being imported.
struct LibraryView: View {
    /// Whether the window of the Library is the one the user is working in.
    @Environment(\.controlActiveState) private var controlActiveState

    /// Model context of the store that the checks of the catalogs are recorded in.
    @Environment(\.modelContext) private var modelContext

    /// Key of the user default that holds the name of the catalog that was last selected.
    static let catalogNameKey = "LibraryView.catalog"

    /// Name of the catalog that was last selected, which is selected when the window opens, and whenever the command
    /// that checks for updates names the catalog that has them.
    @AppStorage(LibraryView.catalogNameKey) private var catalogName: String?

    /// Catalogs in the store, in order of their names.
    @Query(sort: \OriginIndex.name) private var originIndexes: [OriginIndex]

    /// Whether the sheet that adds a catalog is shown.
    @State private var isAddingCatalog = false

    /// Source that is opened to show its content in place of its catalog, or empty when none is.
    @State private var openedSources: [Source] = []

    /// Catalog that the user is asked to confirm removing, or `nil` when none is.
    @State private var removingOriginIndex: OriginIndex?

    /// Catalog of the selection as it was read, or the error that stopped it, or `nil` while it is being read.
    @State private var result: Result<Catalog, any Error>?

    /// Catalog or kind of content selected in the sidebar.
    @State private var selection: Selection?

    /// Sources that have been imported, from any catalog.
    @Query(SourceIndex.fetchDescriptorForImported()) private var sourceIndexes: [SourceIndex]

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                if !sourceIndexes.isEmpty {
                    Section("Library") {
                        Label("Creatures", systemImage: "pawprint")
                            .tag(Selection.entity(.creature))
                        Label("Spells", systemImage: "sparkles")
                            .tag(Selection.entity(.spell))
                    }
                }

                Section("Catalogs") {
                    ForEach(originIndexes) { originIndex in
                        Label(originIndex.name, systemImage: "books.vertical")
                            .tag(Selection.catalog(originIndex.persistentModelID))
                    }
                }
            }
            .onDeleteCommand {
                removingOriginIndex = selectedOriginIndex
            }
            .safeAreaInset(edge: .bottom, alignment: .leading) {
                HStack {
                    Button("Add Catalog…", systemImage: "plus") {
                        isAddingCatalog = true
                    }

                    Spacer()

                    Button("Remove Catalog…", systemImage: "minus") {
                        removingOriginIndex = selectedOriginIndex
                    }
                    .labelStyle(.iconOnly)
                    .disabled(selectedOriginIndex == nil)
                }
                .buttonStyle(.borderless)
                .padding()
            }
            .navigationSplitViewColumnWidth(220)
        } detail: {
            Group {
                if case let .entity(entity) = selection, entity == .creature {
                    CreatureBrowser()
                        .navigationTitle("Creatures")
                } else if case let .entity(entity) = selection, entity == .spell {
                    SpellBrowser()
                        .navigationTitle("Spells")
                } else if originIndexes.isEmpty {
                    ContentUnavailableView {
                        Label("Your Library is empty", systemImage: "books.vertical")
                    } description: {
                        Text("""
                        Add a 5etools site, GitHub repository or folder. Then choose the books and adventures to import.
                        """)
                    } actions: {
                        Button("Add Catalog…") {
                            isAddingCatalog = true
                        }
                    }
                } else if let originIndex = selectedOriginIndex {
                    switch result {
                    case let .success(catalog):
                        NavigationStack(path: $openedSources) {
                            CatalogView(catalog: catalog, update: try? originIndex.update) { source in
                                openedSources = [source]
                            }
                            .navigationTitle(originIndex.name)
                            .navigationSubtitle(subtitle(of: originIndex))
                            .navigationDestination(for: Source.self) { source in
                                CreatureBrowser(source: source)
                                    .navigationTitle(source.name)
                            }
                        }
                    case let .failure(error):
                        ContentUnavailableView {
                            Label("This catalog can't be read", systemImage: "exclamationmark.triangle")
                        } description: {
                            Text(error.localizedDescription)
                        }
                    case nil:
                        ProgressView()
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ImportBar()
            }
        }
        .task(id: ReadID(originData: selectedOriginIndex?.originData, updateData: selectedOriginIndex?.updateData)) {
            await read()
        }
        .task(id: controlActiveState == .key) {
            // A folder or a site may have changed while the user was away from the window. One that can't be reached
            // now keeps what the last check found, and nobody asked to be told.
            if controlActiveState == .key {
                let librarian = await Librarian.detached(modelContainer: modelContext.container)
                _ = try? await librarian.checkOrigins(ignoringInterval: false)
            }
        }
        .onAppear {
            // Without a catalog to remember, the first is as good as any.
            if selection == nil {
                let originIndex = originIndexes.first { $0.name == catalogName } ?? originIndexes.first
                if let originIndex {
                    selection = .catalog(originIndex.persistentModelID)
                }
            }
        }
        .onChange(of: selection) {
            openedSources = []
        }
        .onChange(of: sourceIndexes.isEmpty) { _, isEmpty in
            // The kinds of content leave the sidebar with the last source, and one of them may be selected.
            if isEmpty, case .entity = selection {
                if let originIndex = originIndexes.first(where: { $0.name == catalogName }) ?? originIndexes.first {
                    selection = .catalog(originIndex.persistentModelID)
                } else {
                    selection = nil
                }
            }
        }
        .onChange(of: selectedOriginIndex?.name) { _, name in
            if let name {
                catalogName = name
            }
        }
        .onChange(of: catalogName) { _, name in
            if let originIndex = originIndexes.first(where: { $0.name == name }) {
                selection = .catalog(originIndex.persistentModelID)
            }
        }
        .sheet(isPresented: $isAddingCatalog) {
            AddCatalogSheet(selection: $selection)
        }
        .sheet(item: $removingOriginIndex) { originIndex in
            RemoveCatalogSheet(originIndex: originIndex)
        }
        .onChange(of: originIndexes.count) { oldCount, count in
            // Once the catalog that was selected is removed, the first is as good as any.
            if count < oldCount, case .catalog = selection, selectedOriginIndex == nil {
                if let originIndex = originIndexes.first {
                    selection = .catalog(originIndex.persistentModelID)
                } else {
                    selection = nil
                }
            }
        }
    }

    /// Catalog that is selected, once the store lists it.
    ///
    /// A catalog is selected as it is added, which may be a moment before the store lists it here.
    private var selectedOriginIndex: OriginIndex? {
        guard case let .catalog(persistentModelID) = selection else { return nil }

        return originIndexes.first { $0.persistentModelID == persistentModelID }
    }

    /// Returns the subtitle of the window for a catalog: where it comes from, and its version with the version it can
    /// be updated to.
    /// - Parameter originIndex: Catalog that is shown.
    /// - Returns: Text of the subtitle, which is empty for a catalog whose origin can't be read.
    private func subtitle(of originIndex: OriginIndex) -> Text {
        guard let address = try? originIndex.origin.displayString else { return Text(verbatim: "") }

        return switch (originIndex.version, originIndex.updateVersion) {
        case let (version?, updateVersion?): Text("\(address) · Version \(version), \(updateVersion) available")
        case let (version?, nil): Text("\(address) · Version \(version)")
        case (nil, _): Text(verbatim: address)
        }
    }

    /// Reads the catalog that is selected, with the access the user gave to its folder.
    ///
    /// A catalog that is read again, because a check found it at another version, is shown as it was until then.
    private func read() async {
        guard let originIndex = selectedOriginIndex else {
            result = nil
            return
        }

        do {
            let origin = try originIndex.accessibleOrigin
            if case let .success(catalog) = result, catalog.origin.isSamePlace(as: origin) {} else {
                result = nil
            }

            let catalog = try await origin.accessing {
                let progress = ProgressManager(totalCount: 1).subprogress(assigningCount: 1)
                return try await ContentLoader(origin: origin).catalog(progress: progress)
            }
            result = .success(catalog)
        } catch {
            // A task that is cancelled is reading a catalog that is no longer selected.
            if !Task.isCancelled {
                result = .failure(error)
            }
        }
    }
}

extension LibraryView {
    /// What is selected in the sidebar, which the rest of the window shows.
    enum Selection: Hashable {
        /// A catalog, by the identifier of its ``OriginIndex``, whose sources are shown.
        case catalog(PersistentIdentifier)

        /// A kind of content, of which everything imported is shown.
        case entity(Entity)
    }
}

extension LibraryView {
    /// What the catalog that is shown was read for, which is read again when any of it changes.
    private struct ReadID: Equatable {
        /// Origin of the catalog that is selected, as the store keeps it.
        var originData: Data?

        /// Origin that the last check found the catalog can be updated to, as the store keeps it.
        var updateData: Data?
    }
}

#Preview {
    LibraryView()
        .environment(ImportProgress())
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
}
