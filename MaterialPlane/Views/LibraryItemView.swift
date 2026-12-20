//
//  LibraryItemView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import SwiftUI

struct LibraryItemView: View {
    let item: LibraryItem

    @State private var section: LibrarySection = .bestiary

    var body: some View {
        Group {
            switch section {
            case .bestiary:
                LibraryBestiaryView()
            case .spells:
                LibrarySpellsView()
            }
        }
        .navigationTitle(item.name)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Section", selection: $section) {
                    Text("Bestiary")
                        .tag(LibrarySection.bestiary)
                    Text("Spells")
                        .tag(LibrarySection.spells)
                }
                .pickerStyle(.segmented)
            }
        }
    }
}

extension LibraryItemView {
    /// Section of a book or adventure shown in the library.
    enum LibrarySection {
        /// Creatures of the book or adventure.
        case bestiary

        /// Spells of the book or adventure.
        case spells
    }
}

#Preview(traits: .contentIndex) {
    NavigationStack {
        LibraryItemView(item: LibraryItem(id: "Content", kind: .book, name: "Content"))
    }
}
