//
//  CreatureRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import FifthEdition
import SwiftUI

struct CreatureRow: View {
    let creature: Creature

    var body: some View {
        HStack {
            Image(nsImage: creature.tokenImage)
                .resizable()
                .scaledToFit()
                .frame(width: 50, height: 50)

            VStack(alignment: .leading) {
                Text("\(creature.name)")
                    .font(.headline)

                Text("\(creature.size) \(creature.type)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let challengeRating = creature.challengeRating {
                    Text("CR \(challengeRating)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .draggable(creature) {
            Image(nsImage: creature.tokenImage)
                .resizable()
                .scaledToFit()
                .frame(width: 50 * CGFloat(creature.gridSquares),
                       height: 50 * CGFloat(creature.gridSquares))
        }
    }
}

#Preview {
    let creature = Creature(name: "Adult Red Dragon",
                            source: "MM",
                            size: [.huge],
                            type: [.dragon],
                            challenge: 17)

    CreatureRow(creature: creature)
        .padding()
}
