//
//  LibraryView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import Foundation
import SwiftData
import SwiftUI

/// View of the Library: the catalogs that the user has added, the sources they offer, and those being imported.
struct LibraryView: View {
    /// Name of the catalog that was last selected, which is selected when the window opens.
    @AppStorage("LibraryView.catalog") private var catalogName: String?

    /// Catalogs in the store, in order of their names.
    @Query(sort: \OriginIndex.name) private var originIndexes: [OriginIndex]

    /// Whether the sheet that adds a catalog is shown.
    @State private var isAddingCatalog = false

    /// Catalog that the user is asked to confirm removing, or `nil` when none is.
    @State private var removingOriginIndex: OriginIndex?

    /// Catalog of the selection as it was read, or the error that stopped it, or `nil` while it is being read.
    @State private var result: Result<Catalog, any Error>?

    /// Catalog selected in the sidebar.
    @State private var selection: PersistentIdentifier?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Catalogs") {
                    ForEach(originIndexes) { originIndex in
                        Label(originIndex.name, systemImage: "books.vertical")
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
                if originIndexes.isEmpty {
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
                        CatalogView(catalog: catalog)
                            .navigationTitle(originIndex.name)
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
        .task(id: selectedOriginIndex?.persistentModelID) {
            await read()
        }
        .onAppear {
            // Without a catalog to remember, the first is as good as any.
            if selection == nil {
                let originIndex = originIndexes.first { $0.name == catalogName } ?? originIndexes.first
                selection = originIndex?.persistentModelID
            }
        }
        .onChange(of: selectedOriginIndex?.name) { _, name in
            if let name {
                catalogName = name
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
            if count < oldCount, selectedOriginIndex == nil {
                selection = originIndexes.first?.persistentModelID
            }
        }
    }

    /// Catalog that is selected, once the store lists it.
    ///
    /// A catalog is selected as it is added, which may be a moment before the store lists it here.
    private var selectedOriginIndex: OriginIndex? {
        originIndexes.first { $0.persistentModelID == selection }
    }

    /// Reads the catalog that is selected, with the access the user gave to its folder.
    private func read() async {
        result = nil
        guard let originIndex = selectedOriginIndex else { return }

        do {
            let origin = try originIndex.accessibleOrigin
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

#Preview {
    LibraryView()
        .environment(ImportProgress())
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
}
