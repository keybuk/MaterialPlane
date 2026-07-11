//
//  HomebrewContentView.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/6/26.
//

import FifthEdition
import SwiftUI

struct HomebrewContentView: View {
    @Environment(\.dismiss) var dismiss

    let homebrewContent: [HomebrewContent]

    @Binding var selection: Set<String>

    @State private var homebrew: Homebrew?
    @State private var isPresenting = false

    var body: some View {
        HomebrewContentList(homebrewContent: homebrewContent, selection: $selection)
            .navigationSubtitle("Homebrew")

        Divider()

        HStack {
            Button {}
                label: {
                    Text("Add from File...")
                }
            Spacer()

            Button {
                Task {
                    let decoder = JSONDecoder()
                    for content in homebrewContent.filter({ selection.contains($0.path) }) {
                        do {
                            let (data, response) = try await URLSession.shared.data(from: content.url)
                            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                                throw URLError(.badServerResponse)
                            }

                            homebrew = try decoder.decode(Homebrew.self, from: data)
                            guard let homebrew else { return }

                            for creature in homebrew.monster {
                                if case let .url(url) = creature.tokenHref, let tokenURL = creature.tokenURL {
                                    print(url)

                                    try? FileManager.default.createDirectory(at: tokenURL.deletingLastPathComponent(),
                                                                             withIntermediateDirectories: true)

                                    _ = try? await URLSession.shared.download(from: url, into: tokenURL)
                                }
                            }
                            print("DONE")
                            isPresenting = true
                        } catch {
                            print("ERROR")
                            print(error)
                        }
                    }
                }
            } label: {
                Text("Add Homebrew")
            }
            .keyboardShortcut(.defaultAction)
            .disabled(selection.isEmpty)
        }
        .padding()
        .sheet(isPresented: $isPresenting, content: {
            if let homebrew {
                List(homebrew.monster, id: \.name) { creature in
                    CreatureRow(creature: creature)
                }
                .frame(minHeight: 400)
            } else {
                Text("No Monsters")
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

    HomebrewContentView(homebrewContent: homebrewContent, selection: $selection)
}
