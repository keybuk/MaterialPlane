//
//  LibraryBestiaryView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/19/26.
//

import SwiftUI

struct LibraryBestiaryView: View {
    @State private var searchText: String = ""
    @State private var searchClassic = false
    @State private var selection: CreatureIndex?

    var body: some View {
        HSplitView {
            // TODO: Only list the creatures of the book or adventure.
            CreatureList(searchText: searchText, searchClassic: searchClassic, selection: $selection)
                .frame(minWidth: 200, idealWidth: 250, maxWidth: 400)

            Group {
                if let selection {
                    ScrollView {
                        CreatureView(creature: selection.creature)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    ContentUnavailableView("No Creature Selected", systemImage: "pawprint")
                }
            }
            .frame(minWidth: 400, maxWidth: .infinity, maxHeight: .infinity)
        }
        .searchable(text: $searchText)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker("Edition", selection: $searchClassic) {
                        Text("5e")
                            .tag(true)
                        Text("5.5e")
                            .tag(false)
                    }
                    .pickerStyle(.inline)
                } label: {
                    Label("Filter", systemImage: "line.3.horizontal.decrease")
                }
            }
        }
    }
}

#Preview(traits: .contentIndex) {
    NavigationStack {
        LibraryBestiaryView()
    }
}
