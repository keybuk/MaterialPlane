//
//  CreatureRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import FifthEdition
import FifthEditionUI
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
    }
}

#Preview {
    CreatureRow(creature: PreviewContent.creature("Adult Red Dragon", source: "XMM"))
        .padding()
}
