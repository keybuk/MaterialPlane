//
//  LibraryGrid.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import SwiftUI

struct LibraryGrid: View {
    let items: [LibraryItem]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 20, alignment: .top)],
                      alignment: .leading,
                      spacing: 20)
            {
                Section {
                    ForEach(items.filter { $0.kind == .book }) { item in
                        NavigationLink(value: item) {
                            LibraryCover(item: item)
                        }
                    }
                } header: {
                    Text("Books")
                        .font(.title2)
                }

                Section {
                    ForEach(items.filter { $0.kind == .adventure }) { item in
                        NavigationLink(value: item) {
                            LibraryCover(item: item)
                        }
                    }
                } header: {
                    Text("Adventures")
                        .font(.title2)
                }
            }
            .buttonStyle(.plain)
            .padding()
        }
        .navigationTitle("Library")
    }
}

#Preview {
    NavigationStack {
        LibraryGrid(items: LibraryItem.placeholders)
    }
}
