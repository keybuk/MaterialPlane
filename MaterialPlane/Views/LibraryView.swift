//
//  LibraryView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/29/26.
//

import SwiftData
import SwiftUI

/// View of the Library: the catalogs that the user has added, and the sources they offer.
struct LibraryView: View {
    /// Catalogs in the store, in order of their names.
    @Query(sort: \OriginIndex.name) private var originIndexes: [OriginIndex]

    /// Whether the sheet that adds a catalog is shown.
    @State private var isAddingCatalog = false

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
            .safeAreaInset(edge: .bottom, alignment: .leading) {
                Button("Add Catalog…", systemImage: "plus") {
                    isAddingCatalog = true
                }
                .buttonStyle(.borderless)
                .padding()
            }
            .navigationSplitViewColumnWidth(220)
        } detail: {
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
            }
        }
        .sheet(isPresented: $isAddingCatalog) {
            AddCatalogSheet(selection: $selection)
        }
    }
}

#Preview {
    LibraryView()
        .modelContainer(
            for: [OriginIndex.self, SourceIndex.self, EntityIndex.self, MapIndex.self],
            inMemory: true,
        )
}
