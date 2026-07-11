//
//  HomebrewContentList.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/6/26.
//

import FifthEdition
import SwiftUI

struct HomebrewContentList: View {
    let homebrewContent: [HomebrewContent]

    @Binding var selection: Set<String>

    private enum SortBy: Equatable, Hashable {
        case name
        case author
        case added
        case lastModified
    }

    private enum SortOrder: Equatable, Hashable {
        case ascending
        case descending
    }

    @State private var edition: Set<Edition> = [.legacy, .modern]
    @State private var status: Set<Homebrew.Meta.Status> = [.ready]
    @State private var searchText: String = ""
    @State private var showPartnered: Bool = true
    @State private var sortBy = SortBy.name
    @State private var sortOrder = SortOrder.ascending

    var body: some View {
        List(filteredHomebrewContent, selection: $selection) { homebrew in
            HomebrewContentRow(homebrew: homebrew)
        }
        .textSelection(.enabled)
        .searchable(text: $searchText)
        .toolbar {
            ToolbarItemGroup(placement: .secondaryAction) {
                Menu {
                    Toggle(isOn: setBinding($edition, value: .legacy)) {
                        Text("Show 5e (2014)")
                    }
                    Toggle(isOn: setBinding($edition, value: .modern)) {
                        Text("Show 5.5e (2024)")
                    }

                    Divider()

                    Toggle(isOn: setBinding($status, value: .ready)) {
                        Text("Show Ready for Use")
                    }
                    Toggle(isOn: setBinding($status, value: .wip)) {
                        Text("Show Work in Progress")
                    }
                    Toggle(isOn: setBinding($status, value: .invalid)) {
                        Text("Show Invalid")
                    }
                    Toggle(isOn: setBinding($status, value: .deprecated)) {
                        Text("Show Deprecated")
                    }

                    Divider()

                    Toggle(isOn: $showPartnered) {
                        Text("Show Partnered")
                    }
                } label: {
                    Label("Filter", systemImage: "line.3.horizontal.decrease")
                }
                .labelStyle(.iconOnly)
                .menuIndicator(.hidden)

                Menu {
                    Picker("By", selection: $sortBy) {
                        Text("Name")
                            .tag(SortBy.name)
                        Text("Author")
                            .tag(SortBy.author)
                        Text("Date Added")
                            .tag(SortBy.added)
                        Text("Date Last Modified")
                            .tag(SortBy.lastModified)
                    }
                    .labelsHidden()

                    Divider()

                    Picker("Order", selection: $sortOrder) {
                        switch sortBy {
                        case .author, .name:
                            Text("Ascending")
                                .tag(SortOrder.ascending)
                            Text("Descending")
                                .tag(SortOrder.descending)
                        case .added, .lastModified:
                            Text("Newest First")
                                .tag(SortOrder.descending)
                            Text("Oldest First")
                                .tag(SortOrder.ascending)
                        }
                    }
                    .labelsHidden()
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down")
                }
                .labelStyle(.iconOnly)
                .menuIndicator(.hidden)
                .pickerStyle(.inline)
            }
        }
        .onChange(of: sortBy) {
            switch sortBy {
            case .author, .name: sortOrder = .ascending
            case .added, .lastModified: sortOrder = .descending
            }
        }
    }

    private var filteredHomebrewContent: [HomebrewContent] {
        homebrewContent
            .filter {
                searchText.isEmpty
                    ? true
                    : $0.name.localizedCaseInsensitiveContains(searchText)
                        || $0.author.localizedCaseInsensitiveContains(searchText)
            }
            .filter {
                edition.contains($0.edition) && status.contains($0.status)
            }
            .filter {
                showPartnered || !$0.isPartnered
            }
            .sorted { a, b in
                let ordered = switch sortBy {
                case .name: a.name < b.name
                case .author: a.author < b.author
                case .added: (a.added ?? Date(timeIntervalSince1970: 0)) < (b.added ?? Date(timeIntervalSince1970: 0))
                case .lastModified: a.lastModified < b.lastModified
                }
                return sortOrder == .ascending ? ordered : !ordered
            }
    }

    private func setBinding<V>(_ set: Binding<Set<V>>, value: V) -> Binding<Bool> {
        Binding(get: {
            set.wrappedValue.contains(value)
        }, set: { newValue in
            if newValue {
                set.wrappedValue.insert(value)
            } else {
                set.wrappedValue.remove(value)
            }
        })
    }
}

#Preview {
    @Previewable @State var homebrewContent = [
        HomebrewContent(path: "adventure/Scotty; Taleria.json",
                        name: "Taleria",
                        abbreviation: "SJR-Tal",
                        author: "Scotty",
                        edition: .legacy,
                        lastModified: DateComponents(calendar: Calendar(identifier: .iso8601),
                                                     year: 2019,
                                                     month: 11,
                                                     day: 21).date!,
                        entities: [.adventure, .monster]),
        HomebrewContent(path: "adventure/Mr.Rhexx; Sands of Doom.json",
                        name: "Sands of Doom",
                        abbreviation: "SoD'24",
                        author: "Mr.Rhexx",
                        edition: .modern,
                        published: Date(timeIntervalSince1970: 1_651_449_600),
                        added: Date(timeIntervalSince1970: 1_763_070_112),
                        lastModified: Date(timeIntervalSince1970: 1_773_323_977),
                        entities: [.adventure, .monster, .item]),
    ]
    @Previewable @State var selection: Set<String> = []

    HomebrewContentList(homebrewContent: homebrewContent, selection: $selection)
}
