//
//  HomebrewContentRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 5/6/26.
//

import FifthEdition
import SwiftUI

struct HomebrewContentRow: View {
    let homebrew: HomebrewContent

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("\(homebrew.name)")
                    .font(.headline)
                Text("\(homebrew.author)")

                HStack {
                    switch homebrew.edition {
                    case .legacy: Text("5e")
                    case .modern: Text("5.5e")
                    }

                    #if FIXME
                    ForEach(homebrew.entities.sorted { $0.rawValue < $1.rawValue }, id: \.rawValue) { entity in
                        if let image = entity.image {
                            Text("\(image)")
                        }
                    }
                    #endif
                }
                .font(.caption)
            }
        }
    }
}

extension Entity {
    var image: Image? {
        switch self {
        case .adventure: Image(systemName: "text.book.closed")
        case .book: Image(systemName: "book.closed")
        case .item: Image(systemName: "paperclip")
        case .monster: Image(systemName: "figure.archery")
        default: nil
        }
    }
}

#Preview {
    @Previewable @State var homebrew = HomebrewContent(path: "adventure/Scotty; Taleria.json",
                                                       name: "Taleria",
                                                       abbreviation: "SJR-Tal",
                                                       author: "Scotty",
                                                       edition: .legacy,
                                                       lastModified: DateComponents(
                                                           calendar: Calendar(identifier: .iso8601),
                                                           year: 2019,
                                                           month: 11,
                                                           day: 21,
                                                       ).date!,
                                                       entities: [.adventure, .monster])
    HomebrewContentRow(homebrew: homebrew)
}
