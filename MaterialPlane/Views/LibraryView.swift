//
//  LibraryView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/6/26.
//

import SwiftUI

struct LibraryView: View {
    @State private var homebrewContent: [HomebrewContent] = []
    @State private var homebrewSelection: Set<String> = []

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            VStack(alignment: .leading) {
                List {
                    Section {
                        NavigationLink(value: true) {
                            Label("5etools", systemImage: "flag.filled.and.flag.crossed")
                        }
                    }

                    Section("Homebrew") {
                        NavigationLink(value: true) {
                            Label("Brewed Thing", systemImage: "mug")
                        }
                    }
                }

                HStack {
                    Button {} label: {
                        Image(systemName: "plus")
                            .frame(width: 15, height: 15)
                    }
                    .buttonStyle(.borderless)

                    Button {} label: {
                        Image(systemName: "minus")
                            .frame(width: 15, height: 15)
                    }
                    .buttonStyle(.borderless)
                }
                .padding()
            }
            .toolbar(removing: .sidebarToggle)
            .navigationSplitViewColumnWidth(200)
        } detail: {
            HomebrewContentView(homebrewContent: homebrewContent, selection: $homebrewSelection)
        }
        .task {
            do {
                homebrewContent = try await HomebrewContent.fetch()
            } catch {
                print(error)
            }
        }
    }
}

#Preview {
    LibraryView()
}
