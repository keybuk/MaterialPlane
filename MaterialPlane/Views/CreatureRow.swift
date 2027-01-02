//
//  CreatureRow.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 12/30/25.
//

import FifthEdition
import FifthEditionUI
import SwiftUI

/// Row showing a creature's token, name, size, type and challenge rating.
struct CreatureRow: View {
    /// Creature to display.
    private let creature: Creature

    /// Initialize a creature row.
    ///
    /// - Parameter creature: Creature to display.
    init(creature: Creature) {
        self.creature = creature
    }

    var body: some View {
        HStack {
            Image(nsImage: creature.tokenImage)
                .resizable()
                .scaledToFit()
                .frame(width: 50, height: 50)

            VStack(alignment: .leading) {
                Text(creature.name)
                    .font(.headline)

                Text("\(creature.size, style: .default) \(creature.type, style: .default)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let challengeRating = creature.challengeRating {
                    Text("CR \(challengeRating, style: .default)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

#Preview {
    CreatureRow(creature: Creature.preview("Adult Red Tape Dragon", source: "XMF"))
        .padding()
}
