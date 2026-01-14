//
//  CreatureRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import FifthEdition
import SwiftUI

struct CreatureRow: View {
    @Environment(\.dungeon) private var dungeon

    let creature: Creature

    var body: some View {
        HStack {
            if let tokenPath = creature.tokenPath,
               let tokenImage = NSImage(contentsOf: URL.applicationSupportDirectory.appending(path: tokenPath))
            {
                Image(nsImage: tokenImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 50, height: 50)
            }

            VStack(alignment: .leading) {
                Text("\(creature.name!)")
                    .font(.headline)

                if creature.size?.count == 1,
                   let size = creature.size?.first,
                   case let .type(type) = creature.type?.type
                {
                    Text("\(size.rawValue.capitalized) \(type.rawValue.capitalized)")
                }

                if let challengeRating = creature.challengeRating?.cr {
                    Text("CR: \(challengeRating)")
                        .font(.caption)
                }
            }
        }
        .draggable(creature) {
            if let tokenPath = creature.tokenPath,
               let tokenImage = NSImage(contentsOf: URL.applicationSupportDirectory.appending(path: tokenPath))
            {
                Image(nsImage: tokenImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 50 * CGFloat(creature.gridSquares),
                           height: 50 * CGFloat(creature.gridSquares))
            }
        }
    }
}

#Preview {
    CreatureRow(creature: Creature(name: "Blink Dog", source: "XMM"))
}
